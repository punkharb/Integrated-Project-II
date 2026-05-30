import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local/app_lock_service.dart';
import '../../../core/services/webauthn_service.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(),
);

final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// WebAuthn ceremony service (R1 "Web WebAuthn"). Resolves to the web impl on
/// web and a stub on mobile/VM via conditional import. Overridable so tests can
/// inject a fake outcome. `keepAlive` — a single instance for the app lifetime.
final webAuthnServiceProvider = Provider<WebAuthnService>(
  (ref) => createWebAuthnService(),
);

// ---------------------------------------------------------------------------
// App lock (PIN on resume after timeout)
// ---------------------------------------------------------------------------

class AppLockNotifier extends StateNotifier<bool> {
  AppLockNotifier() : super(_initial());

  static bool _initial() =>
      FirebaseAuth.instance.currentUser != null &&
      AppLockService().isTimedOut();

  /// Called when the app returns from background. Locks if timed out.
  void checkResume() {
    if (!mounted) return;
    if (FirebaseAuth.instance.currentUser != null &&
        AppLockService().isTimedOut()) {
      state = true;
    }
  }

  /// Called after successful PIN entry or sign-out.
  void unlock() {
    if (!mounted) return;
    AppLockService().markActive();
    state = false;
  }
}

final appLockProvider = StateNotifierProvider<AppLockNotifier, bool>(
  (_) => AppLockNotifier(),
);
