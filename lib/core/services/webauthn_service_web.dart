// Web implementation of [WebAuthnService] using a real `navigator.credentials`
// WebAuthn ceremony (R1 literal "Web WebAuthn").
//
// Trust model: this is a *client-side* user-verification gesture. There is no
// backend relying-party verifier — we never send the attestation/assertion
// anywhere, we only require the platform authenticator to verify the user
// (`userVerification: 'required'`). This mirrors mobile `local_auth`'s
// local-confirmation model. The registered credential id is persisted so that
// subsequent confirmations authenticate against an existing passkey instead of
// re-registering each time.
//
// All WebAuthn option dictionaries are the strongly-typed ones from
// `package:web` (`PublicKeyCredentialCreationOptions`, etc.), fed through the
// `CredentialsContainer.create` / `.get` entry points.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'webauthn_service.dart';

WebAuthnService makeWebAuthnService() => _WebWebAuthnService();

class _WebWebAuthnService implements WebAuthnService {
  @override
  bool get isSupported => globalContext.has('PublicKeyCredential');

  @override
  Future<WebAuthnOutcome> confirm({
    required String uid,
    required String email,
    required String displayName,
    required List<String> registeredCredentialIds,
    required String reason,
  }) async {
    if (!isSupported) {
      return const WebAuthnOutcome(passed: false, unsupported: true);
    }

    final rpId = web.window.location.hostname;
    final challenge = _randomBytes(32).buffer.toJS;

    try {
      final credentials = web.window.navigator.credentials;

      if (registeredCredentialIds.isEmpty) {
        // REGISTER a new platform passkey.
        final publicKey = web.PublicKeyCredentialCreationOptions(
          challenge: challenge,
          rp: web.PublicKeyCredentialRpEntity(name: 'Refix', id: rpId),
          user: web.PublicKeyCredentialUserEntity(
            id: _utf8Buffer(uid),
            name: email.isEmpty ? uid : email,
            displayName: displayName.isEmpty ? email : displayName,
          ),
          pubKeyCredParams: <web.PublicKeyCredentialParameters>[
            web.PublicKeyCredentialParameters(type: 'public-key', alg: -7),
            web.PublicKeyCredentialParameters(type: 'public-key', alg: -257),
          ].toJS,
          authenticatorSelection: web.AuthenticatorSelectionCriteria(
            authenticatorAttachment: 'platform',
            userVerification: 'required',
          ),
          timeout: 60000,
        );
        final cred = await credentials
            .create(web.CredentialCreationOptions(publicKey: publicKey))
            .toDart;
        if (cred == null) {
          return const WebAuthnOutcome(passed: false);
        }
        final pkCred = cred as web.PublicKeyCredential;
        final rawId = pkCred.rawId.toDart.asUint8List();
        return WebAuthnOutcome(
          passed: true,
          newCredentialId: _base64UrlNoPad(rawId),
        );
      } else {
        // AUTHENTICATE against the known credential(s).
        final allow = registeredCredentialIds
            .map(
              (id) => web.PublicKeyCredentialDescriptor(
                type: 'public-key',
                id: _decodeBase64Url(id).buffer.toJS,
              ),
            )
            .toList()
            .toJS;
        final publicKey = web.PublicKeyCredentialRequestOptions(
          challenge: challenge,
          rpId: rpId,
          allowCredentials: allow,
          userVerification: 'required',
          timeout: 60000,
        );
        final cred = await credentials
            .get(web.CredentialRequestOptions(publicKey: publicKey))
            .toDart;
        if (cred == null) {
          return const WebAuthnOutcome(passed: false);
        }
        return const WebAuthnOutcome(passed: true);
      }
    } catch (e) {
      // User cancel, NotAllowedError, timeout, etc. — not "unsupported", a
      // real (recoverable) failure. Caller falls back to password.
      return WebAuthnOutcome(passed: false, message: e.toString());
    }
  }

  Uint8List _randomBytes(int n) {
    final rnd = Random.secure();
    final out = Uint8List(n);
    for (var i = 0; i < n; i++) {
      out[i] = rnd.nextInt(256);
    }
    return out;
  }

  JSArrayBuffer _utf8Buffer(String s) =>
      Uint8List.fromList(utf8.encode(s)).buffer.toJS;

  String _base64UrlNoPad(Uint8List bytes) {
    // Strip '=' padding for compact, URL-safe Firestore storage.
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  Uint8List _decodeBase64Url(String s) {
    // Re-pad to a multiple of 4 before decoding.
    final pad = (4 - (s.length % 4)) % 4;
    return base64Url.decode(s + ('=' * pad));
  }
}
