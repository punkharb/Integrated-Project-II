// Non-web (mobile / VM / test) implementation of [WebAuthnService].
//
// MUST NOT import `dart:js_interop` — this file is what the mobile build and
// the Dart VM test runner compile. WebAuthn is never available here, so
// `isSupported` is false and `confirm` reports `unsupported`, which routes the
// caller to the password fallback (or, on mobile, the local_auth path before
// this service is ever consulted).
import 'webauthn_service.dart';

WebAuthnService makeWebAuthnService() => _StubWebAuthnService();

class _StubWebAuthnService implements WebAuthnService {
  @override
  bool get isSupported => false;

  @override
  Future<WebAuthnOutcome> confirm({
    required String uid,
    required String email,
    required String displayName,
    required List<String> registeredCredentialIds,
    required String reason,
  }) async {
    return const WebAuthnOutcome(passed: false, unsupported: true);
  }
}
