import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/local/local_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/numeric_keypad.dart';
import '../../../shared/widgets/pin_dots.dart';
import 'auth_providers.dart';
import 'onboarding_controller.dart';

class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _entry = '';
  String? _error;
  bool _signingOut = false;

  void _addDigit(int d) {
    if (_entry.length >= 6) return;
    final next = _entry + d.toString();
    setState(() {
      _entry = next;
      _error = null;
    });
    if (next.length == 6) _verify(next);
  }

  void _backspace() {
    if (_entry.isEmpty) return;
    setState(() {
      _entry = _entry.substring(0, _entry.length - 1);
      _error = null;
    });
  }

  Future<void> _verify(String pin) async {
    final pinSvc = ref.read(pinServiceProvider);
    // No PIN set (shouldn't happen post-onboarding) — auto-unlock.
    if (!await pinSvc.hasPin()) {
      ref.read(appLockProvider.notifier).unlock();
      return;
    }
    final ok = await pinSvc.verifyPin(pin);
    if (!mounted) return;
    if (ok) {
      ref.read(appLockProvider.notifier).unlock();
    } else {
      setState(() {
        _entry = '';
        _error = 'Incorrect PIN. Try again.';
      });
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    await ref.read(authRepositoryProvider).signOut();
    // Drop the stored PIN so it doesn't carry over to the next account.
    await ref.read(pinServiceProvider).clear();
    // Wipe account-scoped local caches (draft, recent chats, feed).
    await LocalSession.clearForSignOut();
    if (!mounted) return;
    ref.read(appLockProvider.notifier).unlock();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 56),
            // Logo
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.textPrimary),
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'R',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Refix',
                    style: AppTypography.brand.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
            // Heading
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Welcome back.',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 40,
                  height: 45 / 40,
                  letterSpacing: -0.72,
                  color: Colors.black,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Opacity(
                opacity: 0.8,
                child: Text(
                  'Enter your PIN to continue.',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    height: 20.63 / 16,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 48),
            // PIN dots + counter
            Center(
              child: Column(
                children: [
                  PinDots(length: 6, filled: _entry.length),
                  const SizedBox(height: 12),
                  if (_error != null)
                    Text(
                      _error!,
                      style: AppTypography.bodyM.copyWith(
                        color: AppColors.error,
                      ),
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
            ),
            const Spacer(),
            // Keypad
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: NumericKeypad(onDigit: _addDigit, onBackspace: _backspace),
            ),
            // Sign out
            TextButton(
              onPressed: _signingOut ? null : _signOut,
              child: Text(
                _signingOut ? 'Signing out…' : 'Sign out instead',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  height: 20 / 14,
                  color: AppColors.textMuted,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
