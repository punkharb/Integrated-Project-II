import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import 'post_providers.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider).asData?.value;
    final role = auth?.role ?? UserRole.customer;
    final isMechanic = role == UserRole.mechanic;
    final feed = ref.watch(feedStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: isMechanic ? 'Finds Job' : 'Finds Feed',
        showBack: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.textPrimary),
            onPressed: () {},
            tooltip: 'Search',
          ),
        ],
      ),
      body: feed.when(
        data: (items) {
          if (items.isEmpty) {
            return _Empty(role: role);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.l),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.m),
            itemBuilder: (_, i) {
              final p = items[i];
              return PostCard(
                title: p.title,
                priceLabel:
                    '\$${p.priceMin.toStringAsFixed(0)} – '
                    '\$${p.priceMax.toStringAsFixed(0)}',
                statusLabel: p.status.label,
                location: p.city,
                thumbnailUrl: p.photos.isEmpty ? null : p.photos.first,
                onTap: () => context.push('/post/${p.id}'),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              'Could not load feed: $e',
              style: AppTypography.bodyM.copyWith(color: AppColors.error),
            ),
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        current: NavTab.feed,
        onTap: (t) {
          switch (t) {
            case NavTab.feed:
              break;
            case NavTab.jobs:
              context.go(AppRoutes.jobs);
            case NavTab.post:
              context.push(AppRoutes.postNew);
            case NavTab.chats:
              context.go(AppRoutes.chats);
            case NavTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
      floatingActionButton: isMechanic
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.accentOn,
              icon: const Icon(Icons.add),
              label: const Text('New post'),
              onPressed: () => context.push(AppRoutes.postNew),
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.role});
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 64, color: AppColors.textMuted),
            const SizedBox(height: AppSpacing.l),
            Text(
              role == UserRole.mechanic
                  ? 'No jobs near you yet'
                  : 'No posts yet — be the first',
              style: AppTypography.headingL,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
