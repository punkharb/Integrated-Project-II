// LoginScreen widget test.
//
// Wraps the screen in a minimal MaterialApp + ProviderScope with a
// fake AuthRepository. Asserts the welcome string + form validation
// behavior and that the primary CTA invokes signInWithEmail on the
// repository.

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/auth/presentation/login_screen.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo({this.signInResult});
  Either<Failure, AppUser>? signInResult;
  int signInCalls = 0;
  String? lastEmail;

  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);

  @override
  Future<Either<Failure, AppUser>> signInWithEmail(String e, String p) async {
    signInCalls++;
    lastEmail = e;
    return signInResult ??
        const Right(
          AppUser(uid: 'u1', email: 'a@b.com', role: UserRole.customer),
        );
  }

  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) async =>
      const Left(Failure('nope'));

  @override
  Future<Either<Failure, Unit>> signOut() async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => const Right(unit);

  @override
  Future<void> addWebAuthnCredential(String uid, String credentialId) async {}

  @override
  Future<Either<Failure, String>> createAuthUser(
    String email,
    String password,
  ) async => const Left(Failure('nope'));

  @override
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  ) async => const Left(Failure('nope'));
}

Widget _wrap(Widget child, _FakeAuthRepo fake) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => child),
      GoRoute(
        path: '/onboarding/profile',
        builder: (_, _) => const Scaffold(body: Text('onboarding-stub')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(fake)],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('renders welcome heading + email and password fields', (
    tester,
  ) async {
    final fake = _FakeAuthRepo();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to keep fixing.'), findsOneWidget);
    expect(find.text('EMAIL'), findsOneWidget); // label is uppercased
    expect(find.text('PASSWORD'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('Sign-in CTA validates email format', (tester) async {
    final fake = _FakeAuthRepo();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();

    // Tap the primary CTA with empty fields — validator should block.
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(fake.signInCalls, 0);
  });

  testWidgets('valid credentials forwards to repository.signInWithEmail', (
    tester,
  ) async {
    final fake = _FakeAuthRepo();
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fake.signInCalls, 1);
    expect(fake.lastEmail, 'a@b.com');
  });

  testWidgets('failure response surfaces error message', (tester) async {
    final fake = _FakeAuthRepo(
      signInResult: const Left(Failure('Email or password is wrong.')),
    );
    await tester.pumpWidget(_wrap(const LoginScreen(), fake));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
    await tester.enterText(find.byType(TextFormField).last, 'secret123');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Email or password is wrong.'), findsOneWidget);
  });
}
