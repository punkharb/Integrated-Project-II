import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/onboarding_theme.dart';
import 'onboarding_controller.dart';

class IntroScreens extends ConsumerStatefulWidget {
  const IntroScreens({super.key});

  @override
  ConsumerState<IntroScreens> createState() => _IntroScreensState();
}

class _IntroScreensState extends ConsumerState<IntroScreens> {
  final _pc = PageController();
  int _i = 0;
  bool _submitting = false;
  String? _error;

  // Order per Figma indicators: Don't toss it (1) -> Two sides (2) -> Impact (3).
  static const _pages = <_IntroData>[
    _IntroData(
      title: "Don't toss it.\nRefix it.",
      body:
          'A neighbourhood marketplace for broken things — sell what you '
          "don't want, post what you want repaired.",
      icon: Icons.recycling_outlined,
      canvas: OnboardingColors.canvasDarkGreen,
    ),
    _IntroData(
      title: 'Two sides.\nOne planet.',
      body:
          'Customers post items. Local mechanics quote, repair, and return. '
          'You choose who works on it.',
      icon: Icons.handshake_outlined,
      canvas: Color(0xFF133324),
    ),
    _IntroData(
      title: 'See your impact.\nIn kilograms.',
      body:
          'Every repair you make saves CO₂ vs. buying new. Level up, '
          "earn badges, climb your city's leaderboard.",
      icon: Icons.park_outlined,
      canvas: OnboardingColors.canvasDarkGreenAlt,
    ),
  ];

  Future<void> _finish() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final err = await ref.read(onboardingControllerProvider.notifier).commit();
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _error = err;
      });
      return;
    }
    ref.read(onboardingControllerProvider.notifier).reset();
    context.go(AppRoutes.home);
  }

  void _next() {
    if (_i == _pages.length - 1) {
      _finish();
    } else {
      _pc.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _i == _pages.length - 1;
    final canvas = _pages[_i].canvas;
    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(showSkip: !isLast, onSkip: _finish),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => _IntroPage(data: _pages[i]),
              ),
            ),
            _Footer(
              activeIndex: _i,
              totalPages: _pages.length,
              submitting: _submitting,
              error: _error,
              onContinue: _next,
              isLast: isLast,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.showSkip, required this.onSkip});
  final bool showSkip;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'R',
                    style: AppTypography.caption.copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Refix',
                  style: AppTypography.brand.copyWith(color: Colors.white),
                ),
              ],
            ),
            if (showSkip)
              Opacity(
                opacity: 0.8,
                child: GestureDetector(
                  onTap: onSkip,
                  child: Text(
                    'Skip',
                    style: OnboardingTypography.skip.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.data});
  final _IntroData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 175,
            child: Center(
              child: Icon(data.icon, size: 140, color: Colors.white),
            ),
          ),
          const SizedBox(height: 48),
          Text(data.title, style: OnboardingTypography.heroOnDark),
          const SizedBox(height: 24),
          Text(data.body, style: OnboardingTypography.bodyOnDark),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.activeIndex,
    required this.totalPages,
    required this.submitting,
    required this.error,
    required this.onContinue,
    required this.isLast,
  });

  final int activeIndex;
  final int totalPages;
  final bool submitting;
  final String? error;
  final VoidCallback onContinue;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
      child: Column(
        children: [
          // Page indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalPages, (i) {
              final active = i == activeIndex;
              return Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                child: Container(
                  height: 6,
                  width: active ? 24 : 6,
                  decoration: BoxDecoration(
                    color: active
                        ? OnboardingColors.pageDotActive
                        : OnboardingColors.pageDotInactive,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 32),
          if (error != null) ...[
            Text(
              error!,
              style: AppTypography.bodyM.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
          ],
          if (isLast) ...[
            _OnboardingCta(
              label: 'Create an account',
              loading: submitting,
              onPressed: onContinue,
              fontSize: 16,
            ),
            const SizedBox(height: 12),
            _OnboardingSecondaryCta(
              label: 'I have an account · Sign in',
              onPressed: submitting
                  ? null
                  : () => context.go(AppRoutes.login),
            ),
          ] else
            _OnboardingCta(
              label: 'Continue',
              loading: submitting,
              onPressed: onContinue,
            ),
        ],
      ),
    );
  }
}

class _OnboardingSecondaryCta extends StatelessWidget {
  const _OnboardingSecondaryCta({required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 58, maxWidth: 340),
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 17),
            decoration: BoxDecoration(
              border: Border.all(
                color: OnboardingColors.secondaryBorderOnDark,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 16,
                height: 24 / 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingCta extends StatelessWidget {
  const _OnboardingCta({
    required this.label,
    required this.loading,
    required this.onPressed,
    this.fontSize = 18,
  });

  final String label;
  final bool loading;
  final VoidCallback? onPressed;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      enabled: !loading && onPressed != null,
      child: Material(
        color: OnboardingColors.continueButton,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: loading ? null : onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60, maxWidth: 340),
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    style: OnboardingTypography.continueButton.copyWith(
                      fontSize: fontSize,
                      height: (fontSize == 16 ? 24 : 28) / fontSize,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _IntroData {
  final String title;
  final String body;
  final IconData icon;
  final Color canvas;
  const _IntroData({
    required this.title,
    required this.body,
    required this.icon,
    required this.canvas,
  });
}
