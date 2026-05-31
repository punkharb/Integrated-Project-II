// Feature smoke — initializes Firebase + verifies static surfaces and router wiring.
// app_router.redirect calls FirebaseAuth.instance directly, so Firebase.initializeApp
// must run before the router test pumps. Network required.

import 'package:dartz/dartz.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/core/local/walkthrough_seen_service.dart';
import 'package:repairapp/core/router/app_router.dart';
import 'package:repairapp/core/router/app_routes.dart';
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
  @override
  Future<Either<Failure, String>> createAuthUser(
    String email,
    String password,
  ) async => const Left(Failure('test'));
  @override
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  ) async => const Left(Failure('test'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await Hive.initFlutter();
    if (!Hive.isBoxOpen('app_prefs')) {
      await Hive.openBox('app_prefs');
    }
    // Mark walkthrough seen so the router sends unauthenticated users to
    // /login (the behaviour this test verifies) instead of /walkthrough.
    await WalkthroughSeenService().markSeen();
  });

  group('RepairApp feature smoke', () {
    test('AppRoutes constants are defined and non-empty', () {
      const routes = [
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.home,
        AppRoutes.postNew,
        AppRoutes.postDetail,
        AppRoutes.postQuote,
        AppRoutes.jobs,
        AppRoutes.jobDetail,
        AppRoutes.jobConfirm,
        AppRoutes.chats,
        AppRoutes.chat,
        AppRoutes.profile,
        AppRoutes.profileOther,
        AppRoutes.profileEdit,
        AppRoutes.eco,
        AppRoutes.ecoLeaderboard,
      ];
      for (final r in routes) {
        expect(r, startsWith('/'), reason: 'route must start with /');
        expect(r.length, greaterThan(1));
      }
    });

    test('AppColors palette is fully defined (no nulls)', () {
      expect(AppColors.primary, isA<Color>());
      expect(AppColors.accent, isA<Color>());
      expect(AppColors.surface, isA<Color>());
      expect(AppColors.surfaceAlt, isA<Color>());
      expect(AppColors.background, isA<Color>());
      expect(AppColors.error, isA<Color>());
      expect(AppColors.primaryOn, isA<Color>());
      expect(AppColors.textPrimary, isA<Color>());
      expect(AppColors.textMuted, isA<Color>());
      expect(AppColors.divider, isA<Color>());
    });

    testWidgets('routerProvider builds GoRouter and mounts initial route', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepo()),
          ],
          child: Builder(
            builder: (context) {
              final router = ProviderScope.containerOf(
                context,
              ).read(routerProvider);
              return MaterialApp.router(
                theme: ThemeData(
                  useMaterial3: true,
                  colorScheme: ColorScheme.fromSeed(
                    seedColor: AppColors.primary,
                  ),
                ),
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // GoogleFonts mid-frame race — same fix as app_smoke_test.dart lines 75-95.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 50));
      final exception = tester.takeException();
      if (exception != null) {
        final text = exception.toString();
        final isBenignFontRace =
            text.contains('_scheduleSystemFontsUpdate') ||
            text.contains('systemFonts');
        expect(
          isBenignFontRace,
          isTrue,
          reason:
              'Router test threw a non-font exception (real error): $exception',
        );
      }
      // Unauthenticated session → /login → LoginScreen renders "Welcome back".
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('theme + palette renders without throwing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
          ),
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Smoke OK',
                  style: TextStyle(color: AppColors.textPrimary),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Smoke OK'), findsOneWidget);
    });
  });
}
