import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../shared/widgets/numeric_keypad.dart';
import '../../../shared/widgets/pin_dots.dart';
import 'onboarding_controller.dart';
import 'widgets/pin_scaffold.dart';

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
    return PinScaffold(
      title: 'Set a 6-digit PIN',
      subtitle:
          "You'll use this to sign in and confirm sensitive actions. "
          "Don't reuse a bank PIN.",
      onBack: () => context.go(AppRoutes.onboardingRole),
      stepActive: 0,
      stepCount: 2,
      body: Column(
        children: [
          PinDots(length: 6, filled: _pin.length),
          const SizedBox(height: 16),
          Opacity(
            opacity: 0.6,
            child: Text(
              '${_pin.length} of 6',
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
