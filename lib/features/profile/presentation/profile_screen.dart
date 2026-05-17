import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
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
      appBar: isMe
          ? const AppBrandHeader()
          : NewPostAppBar(onBack: () => context.pop()),
      body: SafeArea(
        top: false,
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (p) {
            if (p == null) return const Center(child: Text('No profile'));
            final icon = kAvatarIcons.firstWhere(
              (a) => a.id == p.avatarId,
              orElse: () => kAvatarIcons.first,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              children: [
                Center(
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: AppColors.ecoGreen,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon.icon, size: 56, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    p.displayName.isEmpty ? 'You' : p.displayName,
                    style: GoogleFonts.instrumentSerif(
                      fontSize: 32,
                      height: 36 / 32,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    '${p.role.id.toUpperCase()}${p.city.isEmpty ? '' : '  •  ${p.city}'}',
                    style: AppTypography.bodyM,
                  ),
                ),
                if (p.bio.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    p.bio,
                    style: AppTypography.bodyL,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                if (isMe) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _PillAction(
                          icon: Icons.edit_outlined,
                          label: 'Edit profile',
                          onTap: () => context.push(AppRoutes.profileEdit),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PillAction(
                          icon: Icons.logout,
                          label: 'Sign out',
                          onTap: () async {
                            await ref.read(authRepositoryProvider).signOut();
                            if (context.mounted) {
                              context.go(AppRoutes.login);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                EcoSummaryCard(uid: uid),
                const SizedBox(height: 16),
                _NavRow(
                  icon: Icons.leaderboard_outlined,
                  label: 'Leaderboard',
                  onTap: () => context.push(AppRoutes.ecoLeaderboard),
                ),
                const SizedBox(height: 8),
                _NavRow(
                  icon: Icons.flag_outlined,
                  label: 'Report a problem',
                  onTap: () => context.push(AppRoutes.report),
                ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: isMe
          ? RefixBottomNav(
              current: RefixTab.profile,
              isMechanic: me?.role.id == 'mechanic',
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
                    context.push(AppRoutes.ecoLeaderboard);
                  case RefixTab.profile:
                    break;
                }
              },
            )
          : null,
    );
  }
}

class _PillAction extends StatelessWidget {
  const _PillAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTypography.bodyM.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyL.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
