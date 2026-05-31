import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/local/app_lock_service.dart';
import '../../../core/services/webauthn_service.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_repository.dart';

part 'auth_providers.g.dart';

@Riverpod(keepAlive: true)
AuthRepository authRepository(AuthRepositoryRef ref) => AuthRepositoryImpl();

@Riverpod(keepAlive: true)
Stream<AppUser?> authState(AuthStateRef ref) =>
    ref.watch(authRepositoryProvider).authStateChanges();

/// WebAuthn ceremony service (R1 "Web WebAuthn"). Single instance for the app
/// lifetime; overridable in tests to inject a fake outcome.
@Riverpod(keepAlive: true)
WebAuthnService webAuthnService(WebAuthnServiceRef ref) =>
    createWebAuthnService();

// ---------------------------------------------------------------------------
// App lock (PIN on resume after timeout)
// ---------------------------------------------------------------------------

@Riverpod(keepAlive: true)
class AppLock extends _$AppLock {
  @override
  bool build() =>
      FirebaseAuth.instance.currentUser != null &&
      AppLockService().isTimedOut();

  /// Called when the app returns from background. Locks if timed out.
  void checkResume() {
    if (FirebaseAuth.instance.currentUser != null &&
        AppLockService().isTimedOut()) {
      state = true;
    }
  }

  /// Called after successful PIN entry or sign-out.
  void unlock() {
    AppLockService().markActive();
    state = false;
  }
}
