import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import 'onboarding_controller.dart';

class PinConfirmScreen extends ConsumerStatefulWidget {
  const PinConfirmScreen({super.key});

  @override
  ConsumerState<PinConfirmScreen> createState() => _PinConfirmScreenState();
}

class _PinConfirmScreenState extends ConsumerState<PinConfirmScreen> {
  String _entry = '';
  String? _error;

  void _add(int d) {
    if (_entry.length >= 6) return;
    setState(() {
      _entry = _entry + d.toString();
      _error = null;
    });
    if (_entry.length == 6) {
      final original = ref.read(onboardingControllerProvider).pin;
      if (_entry == original) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) context.go(AppRoutes.onboardingIntro);
        });
      } else {
        setState(() {
          _error = 'PINs do not match. Try again.';
          _entry = '';
        });
      }
    }
  }

  void _back() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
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
              Text('Confirm your PIN', style: AppTypography.displayL),
              const SizedBox(height: AppSpacing.m),
              Text(
                'Enter the same 6 digits to confirm.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: AppSpacing.xxxl),
              PinDots(length: 6, filled: _entry.length),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.l),
                Center(
                  child: Text(
                    _error!,
                    style: AppTypography.bodyM.copyWith(color: AppColors.error),
                  ),
                ),
              ],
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
