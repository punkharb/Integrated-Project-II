// PinConfirmScreen widget test — verifies mismatch handling, and the
// commit flow introduced when the /onboarding/intro screen was removed.

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/core/services/pin_service.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/auth/presentation/onboarding_controller.dart';
import 'package:repairapp/features/auth/presentation/pin_confirm_screen.dart';

import '../../support/widget_test_helpers.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _OkAuthRepo implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();

  @override
  Future<Either<Failure, AppUser>> signInWithEmail(
    String email,
    String password,
  ) => throw UnimplementedError();

  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) async =>
      Right(AppUser(uid: 'u1', email: req.email, role: req.role));

  @override
  Future<Either<Failure, Unit>> signOut() => throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => throw UnimplementedError();

  @override
  Future<void> addWebAuthnCredential(String uid, String credentialId) async {}

  @override
  Future<Either<Failure, String>> createAuthUser(
    String email,
    String password,
  ) async => const Right('u1');

  @override
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  ) async => Right(AppUser(uid: uid, email: req.email, role: req.role));
}

class _FailAuthRepo extends _OkAuthRepo {
  _FailAuthRepo(this._message);
  final String _message;

  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) async =>
      Left(Failure(_message));

  @override
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  ) async => Left(Failure(_message));
}

// PinService is injectable — override setPin so no secure-storage plugin needed.
class _FakePinService extends PinService {
  @override
  Future<void> setPin(String pin) async {}
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Seeds the onboarding draft with a complete profile + role + pin so that
/// commit() passes the completeness guards inside OnboardingController.
void _seedDraft(ProviderContainer container, {String pin = '123456'}) {
  container.read(onboardingControllerProvider.notifier)
    ..updateProfile(
      displayName: 'Mira',
      email: 'mira@x.com',
      city: '',
      bio: '',
      password: 'secret1',
      confirmPassword: 'secret1',
    )
    ..setRole(UserRole.customer)
    ..setPin(pin);
}

ProviderContainer _container({AuthRepository? authRepo}) => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(authRepo ?? _OkAuthRepo()),
    pinServiceProvider.overrideWith((_) => _FakePinService()),
  ],
);

Widget _wrap(ProviderContainer container) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const PinConfirmScreen()),
      GoRoute(
        path: '/onboarding/pin-set',
        builder: (_, _) => const Scaffold(body: Text('pin-set-stub')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-stub')),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  testWidgets('back arrow navigates to /onboarding/pin-set', (tester) async {
    setPhoneSurface(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('pin-set-stub'), findsOneWidget);
  });

  testWidgets('renders confirm title + subtitle', (tester) async {
    setPhoneSurface(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    expect(find.text('Confirm your PIN'), findsOneWidget);
    expect(find.text('Type the same six digits again.'), findsOneWidget);
  });

  testWidgets('mismatch reveals error and resets entry counter', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final container = _container();
    addTearDown(container.dispose);
    container.read(onboardingControllerProvider.notifier).setPin('123456');
    await tester.pumpWidget(_wrap(container));
    await tester.pump();

    for (final d in ['9', '9', '9', '9', '9', '9']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    expect(find.text('PINs do not match. Try again.'), findsOneWidget);

    // Entry cleared — re-typing one digit should show 1 of 6.
    await tester.tap(find.text('1'));
    await tester.pump();
    expect(find.text('1 of 6'), findsOneWidget);
  });

  testWidgets('matching PIN commits and navigates to /home', (tester) async {
    setPhoneSurface(tester);
    final container = _container();
    addTearDown(container.dispose);
    _seedDraft(container);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();

    for (final d in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    // Allow the 200 ms delay before _commit fires, then settle the async commit.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(find.text('home-stub'), findsOneWidget);
    expect(find.text('PINs do not match. Try again.'), findsNothing);
  });

  testWidgets('commit failure shows error inline', (tester) async {
    setPhoneSurface(tester);
    final container = _container(
      authRepo: _FailAuthRepo('Email already taken'),
    );
    addTearDown(container.dispose);
    _seedDraft(container);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();

    for (final d in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(find.text('Email already taken'), findsOneWidget);
    expect(find.text('home-stub'), findsNothing);
  });
}
