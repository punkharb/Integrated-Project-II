import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import 'onboarding_controller.dart';

class PinSetScreen extends ConsumerStatefulWidget {
  const PinSetScreen({super.key});

  @override
  ConsumerState<PinSetScreen> createState() => _PinSetScreenState();
}

class _PinSetScreenState extends ConsumerState<PinSetScreen> {
  String _pin = '';

  void _add(int d) {
    if (_pin.length >= 6) return;
    setState(() => _pin = _pin + d.toString());
    if (_pin.length == 6) {
      ref.read(onboardingControllerProvider.notifier).setPin(_pin);
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) context.go(AppRoutes.onboardingPinConfirm);
      });
    }
  }

  void _back() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xxl),
              const BackArrowButton(),
              const SizedBox(height: AppSpacing.xxl),
              Text('Set a 6-digit PIN', style: AppTypography.displayL),
              const SizedBox(height: AppSpacing.m),
              Text(
                'Use this PIN to quickly unlock Refix on this device.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: AppSpacing.xxxl),
              PinDots(length: 6, filled: _pin.length),
              const Spacer(),
              NumericKeypad(onDigit: _add, onBackspace: _back),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
