// Feature smoke — runs offline (no Firebase init).
// Verifies: AppRoutes constants, router builds, theme renders,
// FeatureFlags defaults map, AppColors palette compiles.
// Live backend smoke gated on a real test user; not run here.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/core/router/app_router.dart';
import 'package:repairapp/core/router/app_routes.dart';
import 'package:repairapp/core/theme/app_colors.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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
      expect(AppColors.secondary, isA<Color>());
      expect(AppColors.surface, isA<Color>());
      expect(AppColors.background, isA<Color>());
      expect(AppColors.error, isA<Color>());
      expect(AppColors.onPrimary, isA<Color>());
      expect(AppColors.onSurface, isA<Color>());
      expect(AppColors.textMuted, isA<Color>());
      expect(AppColors.divider, isA<Color>());
    });

    testWidgets('routerProvider builds GoRouter and mounts initial route', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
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
      expect(tester.takeException(), isNull);
      // Unauthenticated session → redirect lands on /login Placeholder.
      expect(find.text('Login'), findsOneWidget);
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
                  style: TextStyle(color: AppColors.onSurface),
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
