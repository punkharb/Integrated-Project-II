import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/labeled_text_field.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_button.dart';

/// Web fallback for `BiometricAuthService` (R1 requirement).
///
/// Shows a modal that re-authenticates the current Firebase user via
/// `EmailAuthProvider.credential` — same pattern as
/// `AuthRepositoryImpl.changePassword` (re-auth before sensitive action).
///
/// Returns `true` on successful re-auth, `false` on cancel or any failure.
/// The password value is held in a local controller, never logged, and
/// disposed when the dialog closes.
Future<bool> showWebPasswordConfirm(
  BuildContext context, {
  required String email,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WebPasswordConfirmDialog(email: email),
  );
  return result ?? false;
}

class _WebPasswordConfirmDialog extends StatefulWidget {
  const _WebPasswordConfirmDialog({required this.email});

  final String email;

  @override
  State<_WebPasswordConfirmDialog> createState() =>
      _WebPasswordConfirmDialogState();
}

class _WebPasswordConfirmDialogState extends State<_WebPasswordConfirmDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final pwd = _password.text;
    if (pwd.isEmpty) {
      setState(() => _error = 'Enter your password to confirm.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || (user.email ?? '').isEmpty) {
      setState(() => _error = 'Not signed in.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final cred = EmailAuthProvider.credential(
        email: widget.email,
        password: pwd,
      );
      await user.reauthenticateWithCredential(cred);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      // Do not log `pwd`. Surface a generic friendly message.
      setState(() {
        _busy = false;
        _error =
            e.code == 'wrong-password' ||
                e.code == 'invalid-credential' ||
                e.code == 'invalid-login-credentials'
            ? 'Wrong password — try again.'
            : 'Could not verify — try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not verify — try again.';
      });
    }
  }

  void _cancel() {
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.l,
          AppSpacing.l,
          AppSpacing.l,
          AppSpacing.l,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Confirm your password',
                    style: AppTypography.headingM,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                  onPressed: _busy ? null : _cancel,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            Text(
              'Biometric is unavailable on web. Re-enter your password to '
              'confirm this action.',
              style: AppTypography.bodyM,
            ),
            const SizedBox(height: AppSpacing.l),
            LabeledTextField(
              label: 'Password',
              controller: _password,
              obscure: true,
              autofillHints: const [AutofillHints.password],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.s),
              Text(
                _error!,
                style: AppTypography.bodyS.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.l),
            PrimaryButton(
              label: 'Confirm',
              loading: _busy,
              onPressed: _busy ? null : _confirm,
            ),
            const SizedBox(height: AppSpacing.s),
            SecondaryButton(label: 'Cancel', onPressed: _busy ? null : _cancel),
          ],
        ),
      ),
    );
  }
}
