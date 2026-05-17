import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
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
    ),
    _IntroData(
      title: 'Real impact',
      body:
          'Every fix counts. We track the items saved and the CO₂ kept out of the bin.',
      icon: Icons.eco_outlined,
    ),
    _IntroData(
      title: "Don't toss it",
      body: 'Broken does not mean done. Refix gives stuff a second life.',
      icon: Icons.refresh_outlined,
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.l),
              ProgressStepper(total: _pages.length, current: _i),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _i = i),
                  itemBuilder: (_, i) {
                    final p = _pages[i];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(p.icon, size: 96, color: AppColors.primary),
                        const SizedBox(height: AppSpacing.xxl),
                        Text(
                          p.title,
                          style: AppTypography.displayL,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.m),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            p.body,
                            style: AppTypography.bodyM,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: AppTypography.bodyM.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: AppSpacing.m),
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
              const SizedBox(height: AppSpacing.xl),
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
  const _IntroData({
    required this.title,
    required this.body,
    required this.icon,
  });
}
