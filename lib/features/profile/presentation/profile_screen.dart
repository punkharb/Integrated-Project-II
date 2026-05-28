import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/chat_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../eco/presentation/eco_controller.dart';
import '../../ratings/presentation/ratings_providers.dart';
import '../domain/profile.dart';
import 'profile_providers.dart';

// Figma 35:2489 — profile-screen-specific tokens.
const _kHeroBg = Color(0xFF1A3A2A);
const _kAvatarBg = Color(0xFFD9E6D5);
const _kAvatarBorder = Color(0xFF244535);
const _kEditButtonBg = Color(0xFFC36640);
const _kCardBorder = Color(0xFFEBE8DD);
const _kImpactNumber = Color(0xFF032416);
const _kViewAllLink = Color(0xFF984627);
const _kReviewTagBg = Color(0xFFF7F4E9);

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
      body: SafeArea(
        bottom: false,
        child: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (p) {
            if (p == null) return const Center(child: Text('No profile'));
            return _ProfileContent(
              profile: p,
              uid: uid,
              isMe: isMe,
              ref: ref,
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

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({
    required this.profile,
    required this.uid,
    required this.isMe,
    required this.ref,
  });

  final Profile profile;
  final String uid;
  final bool isMe;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final icon = kAvatarIcons.firstWhere(
      (a) => a.id == profile.avatarId,
      orElse: () => kAvatarIcons.first,
    );
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (!isMe)
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black),
                  onPressed: () => context.pop(),
                ),
              ],
            ),
          )
        else
          const AppBrandHeader(),
        const SizedBox(height: 0),
        _HeroSection(
          profile: profile,
          icon: icon.icon,
          isMe: isMe,
          onSignOut: () async {
            await ref.read(authRepositoryProvider).signOut();
            if (context.mounted) {
              context.go(AppRoutes.login);
            }
          },
        ),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _ImpactCard(uid: uid),
        ),
        const SizedBox(height: 32),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _BadgesSection(profile: profile, uid: uid),
        ),
        const SizedBox(height: 32),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _ReviewsSection(uid: uid, ratingCount: profile.ratingCount),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.profile,
    required this.icon,
    required this.isMe,
    required this.onSignOut,
  });

  final Profile profile;
  final IconData icon;
  final bool isMe;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _kHeroBg,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: _kAvatarBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: _kAvatarBorder, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      offset: Offset(0, 10),
                      blurRadius: 15,
                      spreadRadius: -3,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 56, color: _kAvatarBorder),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName.isEmpty ? 'You' : profile.displayName,
                      style: GoogleFonts.libreCaslonText(
                        fontSize: 32,
                        height: 36 / 32,
                        letterSpacing: -0.8,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profile.email.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          profile.email,
                          style: GoogleFonts.libreCaslonText(
                            fontSize: 14,
                            color: Colors.white,
                            decoration: TextDecoration.underline,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 16),
            // Figma 35:2509-2510 — "Bio" label line + content, both Inter 14
            // white tracking -0.8. Figma uses leading-40 for both lines but
            // that wastes vertical space on long bios — use 20/22 leading.
            Text(
              'Bio',
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 20 / 14,
                letterSpacing: -0.8,
                color: Colors.white,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              profile.bio,
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 22 / 14,
                letterSpacing: -0.8,
                color: Colors.white,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (isMe) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _HeroButton(
                    label: 'Edit',
                    onTap: () => context.push(AppRoutes.profileEdit),
                  ),
                ),
                const SizedBox(width: 21),
                Expanded(
                  child: _HeroButton(label: 'Sign out', onTap: onSignOut),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kEditButtonBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 28 / 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _ImpactCard extends ConsumerWidget {
  const _ImpactCard({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eco = ref.watch(ecoForUidProvider(uid)).asData?.value;
    final co2 = eco?.co2SavedKg ?? 0;
    // Figma "Resold" stat uses kg saved on sell-completed posts; we don't
    // track that split yet — show items-saved instead so the row stays
    // meaningful.
    final itemsSaved = eco?.itemsSavedCount ?? 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ChatColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D032416),
            offset: Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(33),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.eco, size: 40, color: _kAvatarBorder),
                const SizedBox(width: 16),
                Text(
                  'YOUR IMPACT THIS YEAR',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    height: 20 / 14,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w600,
                    color: ChatColors.label,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${co2.toStringAsFixed(0)} kg',
                  style: GoogleFonts.libreCaslonText(
                    fontSize: 48,
                    height: 1,
                    color: _kImpactNumber,
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Opacity(
                    opacity: 0.6,
                    child: Text(
                      'CO₂e',
                      style: GoogleFonts.libreCaslonText(
                        fontSize: 16,
                        color: ChatColors.label,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(height: 1, color: _kCardBorder),
            const SizedBox(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Items saved',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    height: 24 / 16,
                    color: _kImpactNumber,
                  ),
                ),
                Text(
                  '$itemsSaved',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    height: 24 / 16,
                    color: _kImpactNumber,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgesSection extends ConsumerWidget {
  const _BadgesSection({required this.profile, required this.uid});
  final Profile profile;
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eco = ref.watch(ecoForUidProvider(uid)).asData?.value;
    final items = eco?.itemsSavedCount ?? 0;
    final co2 = eco?.co2SavedKg ?? 0;
    final isMech = profile.role == UserRole.mechanic;
    final badges = <_BadgeData>[
      _BadgeData(
        emoji: '🌱',
        label: 'Early Adopter',
        unlocked: items >= 1,
      ),
      _BadgeData(
        emoji: '♻️',
        label: 'Eco Warrior',
        unlocked: co2 >= 100,
      ),
      _BadgeData(
        emoji: '🤝',
        label: 'Helper',
        unlocked: profile.avgRating >= 4.5 && profile.ratingCount >= 5,
      ),
      _BadgeData(
        emoji: isMech ? '🔧' : '⭐',
        label: 'Locked',
        unlocked: false,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'BADGES',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                height: 24 / 16,
                letterSpacing: 0.8,
                color: ChatColors.label,
              ),
            ),
            Text(
              'View all',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                height: 24 / 16,
                color: _kViewAllLink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: badges.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: 150,
          ),
          itemBuilder: (_, i) => _BadgeCard(data: badges[i]),
        ),
      ],
    );
  }
}

class _BadgeData {
  const _BadgeData({
    required this.emoji,
    required this.label,
    required this.unlocked,
  });
  final String emoji;
  final String label;
  final bool unlocked;
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.data});
  final _BadgeData data;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: data.unlocked ? 1 : 0.4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ChatColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kCardBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              offset: Offset(0, 1),
              blurRadius: 1,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(data.emoji, style: const TextStyle(fontSize: 50)),
              const SizedBox(height: 12),
              Text(
                data.label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  height: 24 / 16,
                  color: data.unlocked ? _kImpactNumber : ChatColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewsSection extends ConsumerWidget {
  const _ReviewsSection({required this.uid, required this.ratingCount});
  final String uid;
  final int ratingCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(ratingsForUidProvider(uid));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'Reviews',
              style: GoogleFonts.libreCaslonText(
                fontSize: 24,
                height: 32 / 24,
                color: _kImpactNumber,
              ),
            ),
            const SizedBox(width: 8),
            Opacity(
              opacity: 0.6,
              child: Text(
                '$ratingCount',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  height: 20 / 14,
                  letterSpacing: 0.14,
                  fontWeight: FontWeight.w600,
                  color: ChatColors.label,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        reviews.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text("Couldn't load reviews: $e"),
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
            return Column(
              children: items
                  .map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _ReviewCard(rating: r),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.rating});
  final dynamic rating;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.MMMd();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ChatColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1EEE3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D032416),
            offset: Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD4E7D7),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.person_outline,
                    size: 18,
                    color: _kAvatarBorder,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reviewer',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        height: 20 / 14,
                        letterSpacing: 0.14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1C1C15),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++)
                          Icon(
                            i < (rating.stars as int) ? Icons.star : Icons.star_border,
                            size: 13,
                            color: const Color(0xFFC4A000),
                          ),
                        const SizedBox(width: 8),
                        Text(
                          df.format(rating.createdAt as DateTime),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            height: 16 / 12,
                            color: ChatColors.label,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if ((rating.comment as String).isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                rating.comment as String,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  height: 26 / 16,
                  color: const Color(0xFF1C1C15),
                ),
              ),
            ],
            if ((rating.comment as String).isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ReviewTag('On time'),
                  _ReviewTag('Clear pricing'),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewTag extends StatelessWidget {
  const _ReviewTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _kReviewTagBg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w700,
          color: ChatColors.label,
        ),
      ),
    );
  }
}
