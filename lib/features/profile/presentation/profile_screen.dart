import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/local/local_session.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/chat_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/onboarding_controller.dart';
import '../../eco/presentation/eco_controller.dart';
import '../../ratings/domain/rating.dart';
import '../../ratings/presentation/ratings_providers.dart';
import '../domain/badges.dart';
import '../domain/profile.dart';
import '../../auth/domain/user_role.dart';
import 'profile_providers.dart';

const _kHeroBg = Color(0xFF1A3A2A);
const _kAvatarBg = Color(0xFFD9E6D5);
const _kAvatarBorder = Color(0xFF244535);
const _kEditButtonBg = Color(0xFFC36640);
const _kSignOutBg = Color(0xFFB00020);
const _kCardBorder = Color(0xFFEBE8DD);
const _kImpactNumber = Color(0xFF032416);
const _kViewAllLink = Color(0xFF984627);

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
          error: (e, _) {
            // During sign-out, currentUser drops to null a tick before the
            // Firestore listener is cancelled, so rules reject the read with
            // permission-denied. Render nothing while the router redirects to
            // login instead of flashing a red error.
            if (e is FirebaseException && e.code == 'permission-denied') {
              return const SizedBox.shrink();
            }
            return Center(child: Text(friendlyError(e)));
          },
          data: (p) {
            if (p == null) return const Center(child: Text('No profile'));
            return _ProfileContent(profile: p, uid: uid, isMe: isMe, ref: ref);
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
    final children = <Widget>[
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
          // Clear the device PIN so the next account to sign in here isn't
          // gated by the previous user's PIN on sensitive actions / app lock.
          await ref.read(pinServiceProvider).clear();
          // Wipe account-scoped local caches (draft, recent chats, feed) so a
          // new account doesn't inherit the previous user's data.
          await LocalSession.clearForSignOut();
          if (context.mounted) {
            context.go(AppRoutes.login);
          }
        },
      ),
      const SizedBox(height: 26),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: _ImpactCard(
          uid: uid,
          isMe: isMe,
          showHistory: profile.showHistory,
          showDealsCount: profile.showDealsCount,
        ),
      ),
      const SizedBox(height: 32),
      // Badges are hidden on other people's profiles when they've turned off
      // "Show my badges". Always visible on your own profile.
      if (isMe || profile.showBadges) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _BadgesSection(profile: profile, uid: uid),
        ),
        const SizedBox(height: 32),
      ],
      if (profile.role == UserRole.mechanic) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _PortfolioGrid(uid: uid),
        ),
        const SizedBox(height: 32),
      ],
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: _ReviewsSection(uid: uid),
      ),
      const SizedBox(height: 32),
    ];
    return ListView.builder(
      key: const PageStorageKey('profile_screen'),
      padding: EdgeInsets.zero,
      itemCount: children.length,
      itemBuilder: (_, i) => children[i],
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
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroButton(
                    label: 'History',
                    onTap: () => context.push(AppRoutes.profileHistory),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroButton(
                    label: 'Sign out',
                    color: _kSignOutBg,
                    onTap: onSignOut,
                  ),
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
  const _HeroButton({
    required this.label,
    required this.onTap,
    this.color = _kEditButtonBg,
  });
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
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
  const _ImpactCard({
    required this.uid,
    required this.isMe,
    required this.showHistory,
    required this.showDealsCount,
  });
  final String uid;
  final bool isMe;
  final bool showHistory;
  final bool showDealsCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eco = ref.watch(ecoForUidProvider(uid)).asData?.value;
    final co2 = eco?.co2SavedKg ?? 0;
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
            _DealsDoneRow(
              count: itemsSaved,
              uid: uid,
              isMe: isMe,
              showHistory: showHistory,
              showDealsCount: showDealsCount,
            ),
          ],
        ),
      ),
    );
  }
}

class _DealsDoneRow extends StatelessWidget {
  const _DealsDoneRow({
    required this.count,
    required this.uid,
    required this.isMe,
    required this.showHistory,
    required this.showDealsCount,
  });
  final int count;
  final String uid;
  final bool isMe;
  final bool showHistory;
  final bool showDealsCount;

  // My own history is always reachable; another user's only when they allow it
  // via the "Show my history" privacy toggle.
  bool get _canViewHistory => isMe || showHistory;

  // The count is hidden from others when they've turned off "Show how many
  // deals I've done". My own count is always shown to me.
  bool get _canSeeCount => isMe || showDealsCount;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              'Deals done',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                height: 24 / 16,
                color: _kImpactNumber,
              ),
            ),
            if (_canViewHistory) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, size: 18, color: _kViewAllLink),
            ],
          ],
        ),
        _canSeeCount
            ? Text(
                '$count',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  height: 24 / 16,
                  color: _kImpactNumber,
                ),
              )
            : Text(
                'Private',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  height: 24 / 16,
                  fontStyle: FontStyle.italic,
                  color: ChatColors.muted,
                ),
              ),
      ],
    );
    if (!_canViewHistory) return row;
    return Semantics(
      button: true,
      label: 'Deals done, $count. View history',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push(
          isMe ? AppRoutes.profileHistory : '/profile/$uid/history',
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: row,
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
    final ctx = BadgeEvaluationCtx(
      itemsSaved: eco?.itemsSavedCount ?? 0,
      co2SavedKg: eco?.co2SavedKg ?? 0,
      avgRating: profile.avgRating,
      ratingCount: profile.ratingCount,
      role: profile.role,
      specialityCount: profile.specialities.length,
      hasBio: profile.bio.trim().isNotEmpty,
      hasDisplayName: profile.displayName.trim().isNotEmpty,
      hasEmail: profile.email.trim().isNotEmpty,
    );
    // Show first 4 — prefer unlocked badges so user sees progress immediately,
    // fill remaining slots with locked teasers.
    // Sorted rarest-first: legendary > rare > common.
    final unlocked = kAllBadgesByRarity
        .where((b) => b.unlockedBy(ctx))
        .toList();
    final locked = kAllBadgesByRarity.where((b) => !b.unlockedBy(ctx)).toList();
    final preview = <BadgeDef>[
      ...unlocked.take(4),
      ...locked.take(4 - unlocked.take(4).length),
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
            InkWell(
              onTap: () {
                final me = ref.read(authStateProvider).asData?.value;
                final isMe = uid == me?.uid;
                if (isMe) {
                  context.push(AppRoutes.profileBadges);
                } else {
                  context.push('/profile/$uid/badges');
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  'View all',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    height: 24 / 16,
                    color: _kViewAllLink,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: preview.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: 160,
          ),
          itemBuilder: (_, i) => _BadgeCard(
            badge: preview[i],
            unlocked: preview[i].unlockedBy(ctx),
          ),
        ),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge, required this.unlocked});
  final BadgeDef badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: unlocked ? 1 : 0.4,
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(badge.emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(height: 8),
              Text(
                badge.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  height: 20 / 14,
                  color: unlocked ? _kImpactNumber : ChatColors.muted,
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
  const _ReviewsSection({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(ratingsForUidProvider(uid));
    final count = reviews.asData?.value.length ?? 0;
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
                '$count',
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
          error: (e, _) => Text(friendlyError(e)),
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
                  .map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _ReviewCard(rating: r),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.rating});
  final Rating rating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final df = DateFormat.MMMd();
    final reviewer = ref
        .watch(profileByUidProvider(rating.fromUid))
        .asData
        ?.value;
    final reviewerName = (reviewer?.displayName.trim().isNotEmpty ?? false)
        ? reviewer!.displayName
        : 'Anonymous';
    final avatar = kAvatarIcons.firstWhere(
      (a) => a.id == (reviewer?.avatarId ?? ''),
      orElse: () => kAvatarIcons.first,
    );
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
                  child: Icon(avatar.icon, size: 20, color: _kAvatarBorder),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reviewerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                              i < rating.stars ? Icons.star : Icons.star_border,
                              size: 13,
                              color: const Color(0xFFC4A000),
                            ),
                          const SizedBox(width: 8),
                          Text(
                            df.format(rating.createdAt),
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
                ),
              ],
            ),
            if (rating.comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                rating.comment,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  height: 26 / 16,
                  color: const Color(0xFF1C1C15),
                ),
              ),
            ],
            if (rating.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in rating.tags)
                    _ReviewTag(ratingTagLabel(tag)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PortfolioGrid extends ConsumerWidget {
  const _PortfolioGrid({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(portfolioProvider(uid)).asData?.value ?? [];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'PORTFOLIO',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            height: 24 / 16,
            letterSpacing: 0.8,
            color: ChatColors.label,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemBuilder: (_, i) => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: items[i].photoUrl,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(color: AppColors.surfaceAlt),
              errorWidget: (_, _, _) => Container(color: AppColors.surfaceAlt),
            ),
          ),
        ),
      ],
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
        color: const Color(0xFFF7F4E9),
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF424843),
        ),
      ),
    );
  }
}
