import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../eco/presentation/eco_summary_card.dart';
import 'profile_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.uidOverride});
  final String? uidOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authStateProvider).asData?.value;
    final uid = uidOverride ?? me?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Sign in')));
    }
    final profile = ref.watch(profileByUidProvider(uid));
    final isMe = uid == me?.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: isMe ? 'You' : 'Profile',
        showBack: !isMe,
        actions: [
          if (isMe)
            IconButton(
              icon: const Icon(Icons.edit, color: AppColors.textPrimary),
              onPressed: () => context.push(AppRoutes.profileEdit),
            ),
          if (isMe)
            IconButton(
              icon: const Icon(Icons.logout, color: AppColors.textPrimary),
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
            ),
        ],
      ),
      body: profile.when(
        data: (p) {
          if (p == null) return const Center(child: Text('No profile'));
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: Icon(
                    kAvatarIcons
                        .firstWhere(
                          (a) => a.id == p.avatarId,
                          orElse: () => kAvatarIcons.first,
                        )
                        .icon,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              Center(child: Text(p.displayName, style: AppTypography.headingL)),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  '${p.role.id.toUpperCase()} • ${p.city}',
                  style: AppTypography.bodyM,
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              if (p.bio.isNotEmpty)
                Text(
                  p.bio,
                  style: AppTypography.bodyL,
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: AppSpacing.xl),
              EcoSummaryCard(uid: uid),
              const SizedBox(height: AppSpacing.l),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.l),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.l),
                  ),
                  leading: const Icon(
                    Icons.leaderboard,
                    color: AppColors.primary,
                  ),
                  title: Text('Leaderboard', style: AppTypography.headingM),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.ecoLeaderboard),
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.l),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.l),
                  ),
                  leading: const Icon(
                    Icons.flag_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    'Report a problem',
                    style: AppTypography.headingM,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.report),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
      bottomNavigationBar: isMe
          ? AppBottomNav(
              current: NavTab.profile,
              onTap: (t) {
                switch (t) {
                  case NavTab.feed:
                    context.go(AppRoutes.home);
                  case NavTab.jobs:
                    context.go(AppRoutes.jobs);
                  case NavTab.post:
                    context.push(AppRoutes.postNew);
                  case NavTab.chats:
                    context.go(AppRoutes.chats);
                  case NavTab.profile:
                    break;
                }
              },
            )
          : null,
    );
  }
}
