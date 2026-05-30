import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/numeric_keypad.dart';
import '../../../shared/widgets/pin_dots.dart';
import 'onboarding_controller.dart';
import 'widgets/pin_scaffold.dart';

class PinConfirmScreen extends ConsumerStatefulWidget {
  const PinConfirmScreen({super.key});

  @override
  ConsumerState<PinConfirmScreen> createState() => _PinConfirmScreenState();
}

class _PinConfirmScreenState extends ConsumerState<PinConfirmScreen> {
  String _entry = '';
  String? _error;
  bool _submitting = false;

  void _add(int d) {
    if (_submitting || _entry.length >= 6) return;
    setState(() {
      _entry = _entry + d.toString();
      _error = null;
    });
    if (_entry.length == 6) {
      final original = ref.read(onboardingControllerProvider).pin;
      if (_entry == original) {
        Future.delayed(const Duration(milliseconds: 200), _commit);
      } else {
        setState(() {
          _error = 'PINs do not match. Try again.';
          _entry = '';
        });
      }
    }
  }

  Future<void> _commit() async {
    if (!mounted) return;
    setState(() => _submitting = true);
    final err = await ref.read(onboardingControllerProvider.notifier).commit();
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _error = err;
        _submitting = false;
        _entry = '';
      });
      return;
    }
    ref.read(onboardingControllerProvider.notifier).reset();
    context.go(AppRoutes.home);
  }

  void _back() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return PinScaffold(
      title: 'Confirm your PIN',
      subtitle: 'Type the same six digits again.',
      onBack: () => context.go(AppRoutes.onboardingPinSet),
      stepActive: 1,
      stepCount: 2,
      body: Column(
        children: [
          PinDots(length: 6, filled: _entry.length),
          const SizedBox(height: 16),
          if (_error != null)
            Text(
              _error!,
              style: AppTypography.bodyM.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            )
          else
            Opacity(
              opacity: 0.6,
              child: Text(
                '${_entry.length} of 6',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  height: 20 / 14,
                  color: Colors.black,
                ),
              ),
            ),
        ],
      ),
      keypad: NumericKeypad(onDigit: _add, onBackspace: _back),
    );
  }
}
