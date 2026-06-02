import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../observability/log.dart';

/// Bridges Firebase Auth → Supabase Storage RLS.
///
/// Listens to Firebase ID-token changes and exchanges each new token for a
/// Supabase-compatible JWT via the `firebase-token-exchange` Edge Function.
/// [currentToken] is passed as the `accessToken` factory to [Supabase.initialize]
/// so every Storage request carries the authenticated JWT — enabling
/// auth.uid()-based RLS on the `photo` bucket.
///
/// Token lifecycle: Firebase ID tokens expire in 1 hour. Firebase automatically
/// refreshes them in the background and emits a new event on
/// [FirebaseAuth.idTokenChanges], which re-triggers the exchange here.
///
/// On sign-out the cached token is cleared; Supabase falls back to the anon
/// key (satisfies public-read only — writes are rejected by RLS).
class SupabaseAuthBridge {
  SupabaseAuthBridge._() : _exchangeFn = _defaultExchange;

  /// Test-only constructor. Injects a fake exchange function so tests can
  /// exercise token caching, sign-out, and failure paths without real
  /// Firebase or Supabase instances.
  @visibleForTesting
  SupabaseAuthBridge.forTesting(
    Future<String?> Function(String idToken) exchangeFn,
  ) : _exchangeFn = exchangeFn;

  static final SupabaseAuthBridge instance = SupabaseAuthBridge._();

  final Future<String?> Function(String idToken) _exchangeFn;
  String? _cachedToken;
  StreamSubscription<fb.User?>? _sub;

  /// Returns the current Supabase JWT or null (falls back to anon key).
  /// Pass this method reference as `accessToken` to [Supabase.initialize].
  Future<String?> currentToken() async => _cachedToken;

  /// Starts listening to Firebase ID-token changes and syncing to Supabase.
  /// Call once in main() after both Firebase and Supabase are initialized.
  void startSync() {
    _sub ??= fb.FirebaseAuth.instance.idTokenChanges().listen((
      fb.User? user,
    ) async {
      await handleUserChange(user);
    });
  }

  /// Processes a Firebase user change (sign-in, token refresh, or sign-out).
  /// Exposed for testing — production code uses [startSync] instead.
  @visibleForTesting
  Future<void> handleUserChange(fb.User? user) async {
    if (user == null) {
      _cachedToken = null;
      return;
    }
    await _exchange(user);
  }

  Future<void> _exchange(fb.User user) async {
    const maxAttempts = 3;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final idToken = await user.getIdToken();
        if (idToken == null) return;
        _cachedToken = await _exchangeFn(idToken);
        return;
      } catch (e) {
        if (attempt < maxAttempts) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
        // All attempts exhausted — non-fatal: uploads fall back to anon key,
        // which only satisfies public-read. Writes are rejected by RLS.
        Log.warn(
          'Supabase token exchange failed — Storage writes will be rejected by RLS',
          context: {'error': e.toString()},
        );
        _cachedToken = null;
      }
    }
  }

  static Future<String?> _defaultExchange(String idToken) async {
    final resp = await Supabase.instance.client.functions.invoke(
      'firebase-token-exchange',
      body: {'idToken': idToken},
    );
    return resp.data['access_token'] as String?;
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
  }
}
