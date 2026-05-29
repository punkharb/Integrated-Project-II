import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';
import 'web_password_confirm_modal.dart';

/// Web confirmation gate (R1 "Web WebAuthn").
///
/// Primary path is a real WebAuthn ceremony (`navigator.credentials`) — a
/// client-side user-verification gesture mirroring mobile `local_auth`. Falls
/// back to password re-auth ([showWebPasswordConfirm]) when WebAuthn is
/// unavailable OR when the ceremony fails / is cancelled, so a dismissed passkey
/// prompt never hard-blocks the action.
///
/// Returns `true` when the user is verified, `false` on cancel / not signed in.
///
/// On non-web platforms the injected [webAuthnServiceProvider] resolves to a
/// stub (`isSupported == false`), so this degrades straight to the password
/// modal — callers should still branch on `kIsWeb` before invoking it.
Future<bool> showWebConfirmGate(
  BuildContext context,
  WidgetRef ref, {
  required String reason,
}) async {
  final user = ref.read(authStateProvider).asData?.value;
  final email = user?.email ?? '';
  if (user == null || email.isEmpty) {
    // Not signed in — nothing to confirm against.
    return false;
  }

  final service = ref.read(webAuthnServiceProvider);
  if (service.isSupported) {
    final outcome = await service.confirm(
      uid: user.uid,
      email: email,
      displayName: user.displayName,
      registeredCredentialIds: user.webAuthnCredentialIds,
      reason: reason,
    );
    if (outcome.passed) {
      final newId = outcome.newCredentialId;
      if (newId != null) {
        // Persist the freshly-registered passkey id for next time.
        await ref
            .read(authRepositoryProvider)
            .addWebAuthnCredential(user.uid, newId);
      }
      return true;
    }
    // Not passed: if it was a real failure / cancel (not "unsupported"), fall
    // through to the password fallback rather than hard-blocking.
  }

  if (!context.mounted) return false;
  return showWebPasswordConfirm(context, email: email);
}
