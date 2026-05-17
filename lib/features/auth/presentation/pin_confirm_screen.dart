import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/numeric_keypad.dart';
import '../../../shared/widgets/onboarding_scaffold.dart';
import '../../../shared/widgets/pin_dots.dart';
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
    return OnboardingScaffold(
      title: 'Confirm your PIN',
      subtitle: 'Enter the same 6 digits to confirm.',
      child: Column(
        children: [
          const SizedBox(height: 24),
          PinDots(length: 6, filled: _entry.length),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: AppTypography.bodyM.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 48),
          NumericKeypad(onDigit: _add, onBackspace: _back),
        ],
      ),
    );
  }
}
