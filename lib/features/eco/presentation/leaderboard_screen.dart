import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/eco_impact.dart';

class LeaderboardEntry {
  final String uid;
  final String displayName;
  final int itemsSaved;
  final double co2SavedKg;
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.itemsSaved,
    required this.co2SavedKg,
  });
}

final leaderboardProvider = StreamProvider.autoDispose<List<LeaderboardEntry>>((
  ref,
) {
  final db = FirebaseFirestore.instance;
  // Source = `posts` (not `jobs`) — posts.read is public for any authed
  // user, jobs.read is restricted to participants. Cross-user leaderboard
  // can't read jobs without a rules relaxation. Credit both customer
  // (ownerUid) and mechanic (matchedMechanicUid) so both parties rank.
  return db
      .collection('posts')
      .where('status', isEqualTo: 'done')
      .snapshots()
      .asyncMap((snap) async {
        // Aggregate two parallel maps: item count + CO₂ kg, keyed by uid.
        // Both sides of a done post (ownerUid + matchedMechanicUid) get
        // full credit — matches profile eco card semantics.
        final counts = <String, int>{};
        final co2 = <String, double>{};
        for (final d in snap.docs) {
          final data = d.data();
          final owner = data['ownerUid'] as String?;
          final mech = data['matchedMechanicUid'] as String?;
          final tag = data['tagId'] as String? ?? '';
          final perItem = ecoCo2For(tag);
          if (owner != null && owner.isNotEmpty) {
            counts[owner] = (counts[owner] ?? 0) + 1;
            co2[owner] = (co2[owner] ?? 0) + perItem;
          }
          if (mech != null && mech.isNotEmpty) {
            counts[mech] = (counts[mech] ?? 0) + 1;
            co2[mech] = (co2[mech] ?? 0) + perItem;
          }
        }
        // Rank by CO₂ kg (the visible metric), not raw item count.
        final ranked = co2.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final topN = ranked.take(20).toList();
        if (topN.isEmpty) return const <LeaderboardEntry>[];
        final ids = topN.map((e) => e.key).toList();
        final entries = <LeaderboardEntry>[];
        for (var i = 0; i < ids.length; i += 30) {
          final chunk = ids.skip(i).take(30).toList();
          final users = await db
              .collection('users')
              .where(FieldPath.documentId, whereIn: chunk)
              .get();
          for (final u in users.docs) {
            entries.add(
              LeaderboardEntry(
                uid: u.id,
                displayName: u.data()['displayName'] as String? ?? 'User',
                itemsSaved: counts[u.id] ?? 0,
                co2SavedKg: co2[u.id] ?? 0,
              ),
            );
          }
        }
        entries.sort((a, b) => b.co2SavedKg.compareTo(a.co2SavedKg));
        return entries;
      });
});

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lb = ref.watch(leaderboardProvider);
    final auth = ref.watch(authStateProvider).asData?.value;
    final isMechanic = auth?.role == UserRole.mechanic;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const NewPostAppBar(),
      bottomNavigationBar: RefixBottomNav(
        current: RefixTab.leaderboard,
        isMechanic: isMechanic,
        onPost: () => context.push(AppRoutes.postNew),
        onTap: (t) {
          switch (t) {
            case RefixTab.feed:
              context.go(AppRoutes.home);
            case RefixTab.jobs:
              context.go(AppRoutes.jobs);
            case RefixTab.chats:
              context.go(AppRoutes.chats);
            case RefixTab.post:
              context.push(AppRoutes.postNew);
            case RefixTab.leaderboard:
              break;
            case RefixTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
      body: lb.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                'Leaderboard',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 36,
                  height: 38 / 36,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Top community fixers and savers this month.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: 20),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'No completed posts yet — be the first.',
                    style: AppTypography.bodyM,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...items.asMap().entries.map((e) {
                  final i = e.key;
                  final entry = e.value;
                  final isTop3 = i < 3;
                  final co2 = entry.co2SavedKg;
                  final co2Label = co2 >= 100
                      ? co2.toStringAsFixed(0)
                      : co2 >= 10
                      ? co2.toStringAsFixed(1)
                      : co2.toStringAsFixed(2);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isTop3
                                  ? AppColors.accent
                                  : AppColors.surfaceAlt,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isTop3
                                    ? AppColors.accentOn
                                    : AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.displayName,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            co2Label,
                            style: GoogleFonts.libreCaslonText(
                              fontSize: 22,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text('kg CO₂', style: AppTypography.bodyS),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
