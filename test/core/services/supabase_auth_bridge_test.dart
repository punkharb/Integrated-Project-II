// SupabaseAuthBridge unit tests.
//
// Uses the @visibleForTesting constructor that injects a fake exchange function
// and the `handleUserChange` entry point so tests run without real Firebase
// or Supabase instances. firebase_auth_mocks provides a MockUser whose
// getIdToken() returns a fixed token — sufficient because the bridge test only
// cares about the exchange function receiving *something* and the token being
// cached correctly.

import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/services/supabase_auth_bridge.dart';

void main() {
  group('SupabaseAuthBridge', () {
    test('currentToken returns null before any user change', () async {
      final bridge = SupabaseAuthBridge.forTesting((_) async => 'token');
      expect(await bridge.currentToken(), isNull);
    });

    test('successful exchange caches the returned token', () async {
      final user = MockUser(uid: 'u1', email: 'u@test.com');
      final bridge = SupabaseAuthBridge.forTesting(
        (_) async => 'supabase-jwt',
      );

      await bridge.handleUserChange(user);

      expect(await bridge.currentToken(), 'supabase-jwt');
    });

    test('exchange function receives the Firebase ID token', () async {
      final user = MockUser(uid: 'u1', email: 'u@test.com');
      String? receivedToken;
      final bridge = SupabaseAuthBridge.forTesting((idToken) async {
        receivedToken = idToken;
        return 'supabase-jwt';
      });

      await bridge.handleUserChange(user);

      expect(receivedToken, isNotEmpty);
    });

    test('null user (sign-out) clears the cached token', () async {
      final user = MockUser(uid: 'u1', email: 'u@test.com');
      final bridge = SupabaseAuthBridge.forTesting((_) async => 'supabase-jwt');

      await bridge.handleUserChange(user);
      expect(await bridge.currentToken(), 'supabase-jwt');

      await bridge.handleUserChange(null);

      expect(await bridge.currentToken(), isNull);
    });

    test('exchange failure is non-fatal and clears the cached token', () async {
      final user = MockUser(uid: 'u1', email: 'u@test.com');
      // Seed a token first, then make the next exchange fail.
      var callCount = 0;
      final bridge = SupabaseAuthBridge.forTesting((_) async {
        callCount++;
        if (callCount == 1) return 'old-token';
        throw Exception('network error');
      });

      await bridge.handleUserChange(user); // succeeds
      expect(await bridge.currentToken(), 'old-token');

      await bridge.handleUserChange(user); // fails
      expect(await bridge.currentToken(), isNull);
    });

    test('dispose can be called before startSync without throwing', () {
      final bridge = SupabaseAuthBridge.forTesting((_) async => 'token');
      expect(() => bridge.dispose(), returnsNormally);
    });

    test('dispose is idempotent', () {
      final bridge = SupabaseAuthBridge.forTesting((_) async => 'token');
      bridge.dispose();
      expect(() => bridge.dispose(), returnsNormally);
    });
  });
}
