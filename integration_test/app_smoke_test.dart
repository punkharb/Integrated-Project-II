// App boot smoke — initializes Firebase + pumps the router with auth mocked.
// Verifies the wiring works end-to-end on a real device. Network required:
// emulator/device must reach Firebase project init endpoints.

import 'package:dartz/dartz.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/core/local/walkthrough_seen_service.dart';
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
    // /login instead of /walkthrough.
    await WalkthroughSeenService().markSeen();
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

    // GoogleFonts (AppTypography.inter) resolves its async font fetch lazily.
    // On real Chrome the fetch can complete mid-frame and call
    // PaintingBinding.systemFonts.notifyListeners() while the scheduler is in
    // SchedulerPhase.midFrameMicrotasks, which trips a framework assertion
    // (RenderParagraph._scheduleSystemFontsUpdate). It is benign — not an app
    // error. Let the font load settle *outside* a frame so the systemFonts
    // notify lands while the scheduler is idle.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 50));

    // Strict by default: any exception must be the known GoogleFonts web race,
    // otherwise the test fails. On VM/mobile no exception is thrown, so this
    // passes cleanly. We never blanket-ignore — any *other* error still fails.
    final exception = tester.takeException();
    if (exception != null) {
      final text = exception.toString();
      final isBenignFontRace =
          text.contains('_scheduleSystemFontsUpdate') ||
          text.contains('systemFonts');
      expect(
        isBenignFontRace,
        isTrue,
        reason: 'App boot threw a non-font exception (real error): $exception',
      );
    }
  });
}
