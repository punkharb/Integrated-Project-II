import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/primary_button.dart';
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

  static const _pages = [
    _IntroData(
      title: 'Two sides, one fix',
      body: 'Customers post. Mechanics repair. Everyone wins.',
      icon: Icons.handshake_outlined,
      accent: AppColors.ecoGreen,
    ),
    _IntroData(
      title: 'Real impact',
      body:
          'Every fix counts. We track items saved and CO₂ kept out of the bin.',
      icon: Icons.eco_outlined,
      accent: AppColors.surfaceAlt,
    ),
    _IntroData(
      title: "Don't toss it",
      body: 'Broken does not mean done. Refix gives stuff a second life.',
      icon: Icons.refresh_outlined,
      accent: AppColors.softPink,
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

  @override
  Widget build(BuildContext context) {
    final isLast = _i == _pages.length - 1;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Row(
                children: List.generate(_pages.length, (i) {
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(
                        right: i == _pages.length - 1 ? 0 : 6,
                      ),
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= _i ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (_, i) {
                    final p = _pages[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              color: p.accent,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              p.icon,
                              size: 80,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            p.title,
                            style: GoogleFonts.instrumentSerif(
                              fontSize: 40,
                              height: 44 / 40,
                              letterSpacing: -0.9,
                              color: Colors.black,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            p.body,
                            style: AppTypography.bodyM.copyWith(
                              height: 22 / 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: AppTypography.bodyM.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: 8),
              ],
              PrimaryButton(
                label: isLast ? 'Get started' : 'Next',
                loading: _submitting,
                onPressed: () {
                  if (isLast) {
                    _finish();
                  } else {
                    _pc.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  }
                },
              ),
              const SizedBox(height: 24),
            ],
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
  final Color accent;
  const _IntroData({
    required this.title,
    required this.body,
    required this.icon,
    required this.accent,
  });
}
