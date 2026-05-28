import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import 'job_providers.dart';

class MyJobsScreen extends ConsumerWidget {
  const MyJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).asData?.value?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Sign in to see jobs')));
    }
    final jobs = ref.watch(myJobsProvider(uid));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Jobs', showBack: false),
      body: jobs.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Text('No jobs yet.'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.l),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.m),
            itemBuilder: (_, i) {
              final j = items[i];
              return Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.l),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.l),
                  onTap: () => context.push('/job/${j.id}'),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(AppRadius.l),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.l),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(j.title, style: AppTypography.headingM),
                              const SizedBox(height: 4),
                              Text(
                                '\$${j.agreedPrice.toStringAsFixed(0)} • ${j.status.label}',
                                style: AppTypography.bodyM,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyError(e))),
      ),
      bottomNavigationBar: RefixBottomNav(
        current: RefixTab.jobs,
        isMechanic: true,
        onPost: () => context.push(AppRoutes.postNew),
        onTap: (t) {
          switch (t) {
            case RefixTab.feed:
              context.go(AppRoutes.home);
            case RefixTab.jobs:
              break;
            case RefixTab.post:
              context.push(AppRoutes.postNew);
            case RefixTab.chats:
              context.go(AppRoutes.chats);
            case RefixTab.leaderboard:
              context.push(AppRoutes.ecoLeaderboard);
            case RefixTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
    );
  }
}
