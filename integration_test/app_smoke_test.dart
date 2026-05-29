// App boot smoke — initializes Firebase + pumps the router with auth mocked.
// Verifies the wiring works end-to-end on a real device. Network required:
// emulator/device must reach Firebase project init endpoints.

import 'package:dartz/dartz.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/core/router/app_router.dart';
import 'package:repairapp/core/theme/app_colors.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/firebase_options.dart';

class _FakeAuthRepo implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);
  @override
  Future<Either<Failure, AppUser>> signInWithEmail(String e, String p) async =>
      const Left(Failure('test'));
  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) async =>
      const Left(Failure('test'));
  @override
  Future<Either<Failure, Unit>> signOut() async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => const Right(unit);
  @override
  Future<void> addWebAuthnCredential(String uid, String credentialId) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  });

  testWidgets('App boots without throwing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(_FakeAuthRepo())],
        child: Builder(
          builder: (context) {
            return MaterialApp.router(
              theme: ThemeData(
                useMaterial3: true,
                colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
              ),
              routerConfig: ProviderScope.containerOf(
                context,
              ).read(routerProvider),
            );
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
  });
}
