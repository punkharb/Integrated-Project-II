import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../posts/domain/post.dart';
import '../../posts/domain/post_status.dart';
import '../../posts/presentation/post_providers.dart';
import 'profile_providers.dart';

/// Lists a user's completed deals — posts marked `done` where they were the
/// owner or the matched party. Mirrors the "deals done" count on the profile
/// impact card and is reached from it. Pass [uidOverride] to view another
/// user's history; without it, shows the signed-in user's own.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key, this.uidOverride});

  final String? uidOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authStateProvider).asData?.value;
    final uid = uidOverride ?? me?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Sign in')));
    }
    final isMe = uid == me?.uid;
    final profile = ref.watch(profileByUidProvider(uid)).asData?.value;
    final name = (profile?.displayName.trim().isNotEmpty ?? false)
        ? profile!.displayName
        : 'This user';
    final title = isMe ? 'History' : '$name’s history';

    // Honor the owner's "Show my history" privacy toggle for other viewers.
    // Your own history is always visible to you.
    if (!isMe && profile != null && !profile.showHistory) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(title: title),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: AppSpacing.m),
                Text(
                  'This history is private',
                  style: AppTypography.headingM.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final deals = ref.watch(completedDealsProvider(uid));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(title: title),
      body: deals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              friendlyError(e),
              style: AppTypography.bodyM.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.history,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Text(
                      'No completed deals yet',
                      style: AppTypography.headingM.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      isMe
                          ? 'Deals you finish will show up here.'
                          : 'Nothing to show here yet.',
                      style: AppTypography.bodyM,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.l),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.m),
            itemBuilder: (_, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '${items.length} completed ${items.length == 1 ? 'deal' : 'deals'}',
                    style: AppTypography.label,
                  ),
                );
              }
              return _HistoryCard(post: items[i - 1], uid: uid);
            },
          );
        },
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.post, required this.uid});
  final Post post;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final isOwner = post.ownerUid == uid;
    final isSell = post.category == PostCategory.sell;
    // Role depends on the deal type, not just ownership: on a sale the owner
    // is the seller and the matched user is the buyer; on a repair the owner
    // is the customer and the matched user is the mechanic.
    final roleLabel = isSell
        ? (isOwner ? 'As seller' : 'As buyer')
        : (isOwner ? 'As customer' : 'As mechanic');
    final priceLabel = post.priceMin == post.priceMax
        ? '\$${post.priceMin.toStringAsFixed(0)}'
        : '\$${post.priceMin.toStringAsFixed(0)}–${post.priceMax.toStringAsFixed(0)}';
    final dateLabel = DateFormat.yMMMd().format(post.updatedAt);

    return Semantics(
      button: true,
      label: '${post.title}, completed $dateLabel, $roleLabel',
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.l),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.l),
          onTap: () => context.push('/post/${post.id}'),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.l),
            ),
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.ecoGreen,
                    borderRadius: BorderRadius.circular(AppRadius.m),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isSell ? Icons.sell_outlined : Icons.build_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.title,
                        style: AppTypography.headingM,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$priceLabel • $dateLabel',
                        style: AppTypography.bodyM,
                      ),
                      const SizedBox(height: 6),
                      _Pill(label: roleLabel),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
