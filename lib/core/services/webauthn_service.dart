// WebAuthn confirmation service (R1 literal "Web WebAuthn").
//
// Provides a real `navigator.credentials` ceremony on web as the primary
// user-verification gesture for the two confirmation gates (publishing a post,
// accepting a job). This is a *client-side* user-verification gesture — there
// is no backend relying-party verifier, mirroring the local-confirmation trust
// model of mobile `local_auth`. Password re-auth remains the fallback.
//
// Cross-platform compile contract: `dart:js_interop` is web-only, so the
// concrete implementation is chosen via a conditional import. The mobile build
// pulls in `webauthn_service_stub.dart` (no js_interop) while the web build
// pulls in `webauthn_service_web.dart`. Both expose `makeWebAuthnService()`.
import 'webauthn_service_stub.dart'
    if (dart.library.js_interop) 'webauthn_service_web.dart';

/// Result of a WebAuthn confirmation attempt.
///
/// - [passed] — true when the ceremony succeeded (user verified).
/// - [newCredentialId] — set (base64url, unpadded) when a fresh passkey was
///   just registered; the caller persists it on the user's Firestore doc.
/// - [unsupported] — true when WebAuthn is not available in this environment
///   (e.g. mobile stub, or a browser without `PublicKeyCredential`). The caller
///   treats this distinctly from a real failure and falls back to password.
/// - [message] — optional diagnostic, never surfaced raw to the user.
class WebAuthnOutcome {
  final bool passed;
  final String? newCredentialId;
  final bool unsupported;
  final String? message;

  const WebAuthnOutcome({
    required this.passed,
    this.newCredentialId,
    this.unsupported = false,
    this.message,
  });
}

/// Abstract entry point for the WebAuthn ceremony.
abstract interface class WebAuthnService {
  /// Whether WebAuthn is available in the current environment.
  bool get isSupported;

  /// Runs the ceremony. Registers a new platform passkey when
  /// [registeredCredentialIds] is empty, otherwise authenticates against the
  /// known credentials. Any user cancel / thrown error resolves to
  /// `passed: false` (not `unsupported`) so the caller can fall back without
  /// hard-blocking.
  Future<WebAuthnOutcome> confirm({
    required String uid,
    required String email,
    required String displayName,
    required List<String> registeredCredentialIds,
    required String reason,
  });
}

/// Factory — resolves to the stub on non-web and the real impl on web.
WebAuthnService createWebAuthnService() => makeWebAuthnService();
