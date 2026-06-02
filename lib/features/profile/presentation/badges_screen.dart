import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/chat_theme.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../eco/presentation/eco_controller.dart';
import '../domain/badges.dart';
import 'profile_providers.dart';

const _kCardBorder = Color(0xFFEBE8DD);
const _kRareBg = Color(0xFFEFF8EA);
const _kRareBorder = Color(0xFF244535);
const _kLegendaryBg = Color(0xFFFFE9DF);
const _kLegendaryBorder = Color(0xFFC36640);
const _kHeading = Color(0xFF032416);

class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key, this.uidOverride});
  final String? uidOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authStateProvider).asData?.value;
    final uid = uidOverride ?? me?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Sign in')));
    }
    final profile = ref.watch(profileByUidProvider(uid)).asData?.value;
    final eco = ref.watch(ecoForUidProvider(uid)).asData?.value;
    final isMe = uid == me?.uid;

    // Honor the owner's "Show my badges" privacy toggle for other viewers.
    if (!isMe && profile != null && !profile.showBadges) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _Header(onBack: () => context.pop()),
              const Spacer(),
              const Icon(
                Icons.lock_outline,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'These badges are private',
                style: AppTypography.headingM.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    }

    final ctx = BadgeEvaluationCtx(
      itemsSaved: eco?.itemsSavedCount ?? 0,
      co2SavedKg: eco?.co2SavedKg ?? 0,
      avgRating: profile?.avgRating ?? 0,
      ratingCount: profile?.ratingCount ?? 0,
      role: profile?.role ?? me?.role ?? UserRole.customer,
      specialityCount: profile?.specialities.length ?? 0,
      hasBio: profile?.bio.trim().isNotEmpty ?? false,
      hasDisplayName: profile?.displayName.trim().isNotEmpty ?? false,
      hasEmail: profile?.email.trim().isNotEmpty ?? false,
    );
    final unlockedCount = kAllBadgesByRarity
        .where((b) => b.unlockedBy(ctx))
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: () => context.pop()),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Badges',
                      style: GoogleFonts.libreCaslonText(
                        fontSize: 32,
                        height: 40 / 32,
                        color: _kHeading,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$unlockedCount of ${kAllBadgesByRarity.length} unlocked',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        height: 20 / 14,
                        letterSpacing: 0.14,
                        fontWeight: FontWeight.w600,
                        color: ChatColors.label.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: kAllBadgesByRarity.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            mainAxisExtent: 190,
                          ),
                      itemBuilder: (_, i) {
                        final b = kAllBadgesByRarity[i];
                        return _BadgeTile(
                          badge: b,
                          unlocked: b.unlockedBy(ctx),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            InkResponse(
              radius: 24,
              onTap: onBack,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  size: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Spacer(),
            Text('Refix', style: AppTypography.brand),
            const Spacer(),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.unlocked});
  final BadgeDef badge;
  final bool unlocked;

  Color get _bg => switch (badge.tier) {
    BadgeTier.common => Colors.white,
    BadgeTier.rare => _kRareBg,
    BadgeTier.legendary => _kLegendaryBg,
  };

  Color get _border => switch (badge.tier) {
    BadgeTier.common => _kCardBorder,
    BadgeTier.rare => _kRareBorder,
    BadgeTier.legendary => _kLegendaryBorder,
  };

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: unlocked ? 1 : 0.4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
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
                  fontWeight: FontWeight.w600,
                  color: _kHeading,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                badge.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  height: 16 / 12,
                  color: ChatColors.label,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
