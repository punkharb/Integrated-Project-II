import 'package:flutter_riverpod/flutter_riverpod.dart';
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
