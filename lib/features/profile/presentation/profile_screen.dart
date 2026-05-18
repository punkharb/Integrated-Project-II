import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:intl/intl.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../eco/domain/eco_impact.dart';
import '../../eco/presentation/eco_controller.dart';
import '../../eco/presentation/eco_summary_card.dart';
import '../../ratings/presentation/ratings_providers.dart';
import '../domain/profile.dart';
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
                if (p.email.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _IconRow(icon: Icons.mail_outline, value: p.email),
                ],
                if (p.role == UserRole.mechanic &&
                    p.specialities.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _SpecialityChipsView(specialities: p.specialities),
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
                _BadgesRow(profile: p, uid: uid),
                const SizedBox(height: 24),
                Text('Reviews', style: AppTypography.headingM),
                const SizedBox(height: 8),
                _ReviewsList(uid: uid),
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

class _IconRow extends StatelessWidget {
  const _IconRow({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            style: AppTypography.bodyM.copyWith(color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _SpecialityChipsView extends StatelessWidget {
  const _SpecialityChipsView({required this.specialities});
  final List<String> specialities;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: specialities.map((id) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.ecoGreen,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            specialityLabel(id),
            style: AppTypography.bodyS.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _BadgesRow extends ConsumerWidget {
  const _BadgesRow({required this.profile, required this.uid});
  final Profile profile;
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eco = ref.watch(ecoForUidProvider(uid)).asData?.value;
    final items = eco?.itemsSavedCount ?? 0;
    final co2 = eco?.co2SavedKg ?? 0;
    final isMech = profile.role == UserRole.mechanic;

    // Stable order — locked + unlocked share the same slots so users see
    // what's possible to earn, with greyed-out tiles for the rest.
    final badges = <_Badge>[
      _Badge(
        emoji: '🌱',
        label: 'First Save',
        hint: 'Complete 1 item',
        unlocked: items >= 1,
      ),
      _Badge(
        emoji: '♻️',
        label: 'Eco Hero',
        hint: '100 kg CO₂',
        unlocked: co2 >= 100,
      ),
      _Badge(
        emoji: '⭐',
        label: 'Top Rated',
        hint: '4.5★ + 5 reviews',
        unlocked: profile.avgRating >= 4.5 && profile.ratingCount >= 5,
      ),
      if (isMech)
        _Badge(
          emoji: '🔧',
          label: 'Specialist',
          hint: 'Pick a speciality',
          unlocked: profile.specialities.isNotEmpty,
        ),
      _Badge(
        emoji: '🤝',
        label: 'Trusted Trader',
        hint: '10 items',
        unlocked: items >= 10,
      ),
    ];
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: badges.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => badges[i],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.emoji,
    required this.label,
    required this.hint,
    required this.unlocked,
  });
  final String emoji;
  final String label;
  final String hint;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final textColor = unlocked ? AppColors.primary : AppColors.textMuted;
    return Container(
      width: 100,
      decoration: BoxDecoration(
        color: unlocked ? AppColors.surface : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Opacity(
            opacity: unlocked ? 1.0 : 0.35,
            child: Text(emoji, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTypography.bodyS.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (!unlocked) ...[
            const SizedBox(height: 2),
            Text(
              hint,
              style: AppTypography.bodyS.copyWith(
                color: AppColors.textMuted,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewsList extends ConsumerWidget {
  const _ReviewsList({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(ratingsForUidProvider(uid));
    return reviews.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text('Couldn\'t load reviews: $e'),
      data: (items) {
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'No reviews yet.',
              style: AppTypography.bodyM,
              textAlign: TextAlign.center,
            ),
          );
        }
        final df = DateFormat.yMMMd();
        return Column(
          children: items.map((r) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < 5; i++)
                        Icon(
                          i < r.stars ? Icons.star : Icons.star_border,
                          size: 16,
                          color: AppColors.accent,
                        ),
                      const Spacer(),
                      Text(df.format(r.createdAt), style: AppTypography.bodyS),
                    ],
                  ),
                  if (r.comment.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(r.comment, style: AppTypography.bodyM),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
