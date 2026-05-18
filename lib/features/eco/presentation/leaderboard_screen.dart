import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';

class LeaderboardEntry {
  final String uid;
  final String displayName;
  final int itemsSaved;
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.itemsSaved,
  });
}

final leaderboardProvider = StreamProvider.autoDispose<List<LeaderboardEntry>>((
  ref,
) {
  final db = FirebaseFirestore.instance;
  return db
      .collection('posts')
      .where('status', isEqualTo: 'done')
      .snapshots()
      .asyncMap((snap) async {
        final counts = <String, int>{};
        for (final d in snap.docs) {
          final uid = d.data()['ownerUid'] as String?;
          if (uid == null) continue;
          counts[uid] = (counts[uid] ?? 0) + 1;
        }
        final top = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final topN = top.take(20).toList();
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
              ),
            );
          }
        }
        entries.sort((a, b) => b.itemsSaved.compareTo(a.itemsSaved));
        return entries;
      });
});

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lb = ref.watch(leaderboardProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const NewPostAppBar(),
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
                            ),
                          ),
                          Text(
                            '${entry.itemsSaved}',
                            style: GoogleFonts.libreCaslonText(
                              fontSize: 22,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text('saved', style: AppTypography.bodyS),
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
