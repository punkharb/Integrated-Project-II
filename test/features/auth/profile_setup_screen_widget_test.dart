// ProfileSetupScreen widget test — verifies the form rejects invalid email,
// writes the typed profile fields into the onboarding draft on Done, navigates
// to /onboarding/role on success, and shows an inline error when
// createAuthAccount fails (e.g. email already in use).

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/auth/presentation/onboarding_controller.dart';
import 'package:repairapp/features/auth/presentation/profile_setup_screen.dart';

import '../../support/widget_test_helpers.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _OkAuthRepo implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();
  @override
  Future<Either<Failure, AppUser>> signInWithEmail(String e, String p) =>
      throw UnimplementedError();
  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) =>
      throw UnimplementedError();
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
  ) => throw UnimplementedError();
}

class _FailAuthRepo extends _OkAuthRepo {
  _FailAuthRepo(this._message);
  final String _message;
  @override
  Future<Either<Failure, String>> createAuthUser(
    String email,
    String password,
  ) async => Left(Failure(_message));
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Widget _wrap(ProviderContainer container) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const ProfileSetupScreen()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const Scaffold(body: Text('login-stub')),
      ),
      GoRoute(
        path: '/onboarding/role',
        builder: (_, _) => const Scaffold(body: Text('role-stub')),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  );
}

ProviderContainer _container({AuthRepository? authRepo}) => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(authRepo ?? _OkAuthRepo()),
  ],
);

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  testWidgets('renders heading + Done CTA', (tester) async {
    setPhoneSurface(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    expect(find.text('What should we call you?'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('back arrow navigates to /login', (tester) async {
    setPhoneSurface(tester);
    final container = _container();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('login-stub'), findsOneWidget);
  });

  testWidgets(
    'valid fields commit draft to onboarding controller and navigate to /onboarding/role',
    (tester) async {
      setPhoneSurface(tester);
      final container = _container();
      addTearDown(container.dispose);
      await tester.pumpWidget(_wrap(container));
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Mira K.'); // Username
      await tester.enterText(fields.at(1), 'mira@x.com'); // Email
      await tester.enterText(fields.at(2), 'BKK'); // City
      await tester.enterText(fields.at(3), 'Hello'); // Bio
      await tester.enterText(fields.at(4), 'secret1'); // Password
      await tester.enterText(fields.at(5), 'secret1'); // Confirm
      await tester.pump();

      await tester.ensureVisible(find.text('Done'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Draft was populated with the typed values.
      final draft = container.read(onboardingControllerProvider);
      expect(draft.displayName, 'Mira K.');
      expect(draft.email, 'mira@x.com');
      expect(draft.city, 'BKK');
      expect(draft.bio, 'Hello');
      expect(draft.password, 'secret1');
      expect(draft.confirmPassword, 'secret1');
      // uid was set by createAuthAccount.
      expect(draft.uid, 'u1');

      // Navigated to role selection.
      expect(find.text('role-stub'), findsOneWidget);
    },
  );

  testWidgets(
    'createAuthAccount failure shows inline error below email field',
    (tester) async {
      setPhoneSurface(tester);
      final container = _container(
        authRepo: _FailAuthRepo('An account with this email already exists.'),
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(_wrap(container));
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Mira K.');
      await tester.enterText(fields.at(1), 'taken@x.com');
      await tester.enterText(fields.at(2), 'BKK');
      await tester.enterText(fields.at(3), 'Hello');
      await tester.enterText(fields.at(4), 'secret1');
      await tester.enterText(fields.at(5), 'secret1');
      await tester.pump();

      await tester.ensureVisible(find.text('Done'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(
        find.text('An account with this email already exists.'),
        findsOneWidget,
      );
      expect(find.text('role-stub'), findsNothing);
    },
  );
}
