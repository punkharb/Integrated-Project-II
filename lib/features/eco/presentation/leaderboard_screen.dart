import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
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
      appBar: const AppTopBar(title: 'Leaderboard'),
      body: lb.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('No completed posts yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.l),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s),
            itemBuilder: (_, i) {
              final e = items[i];
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.l),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.l,
                  vertical: AppSpacing.m,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.surfaceAlt,
                      child: Text(
                        '#${i + 1}',
                        style: AppTypography.bodyS.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.m),
                    Expanded(
                      child: Text(e.displayName, style: AppTypography.headingM),
                    ),
                    Text(
                      '${e.itemsSaved} saved',
                      style: AppTypography.bodyM.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
    );
  }
}
