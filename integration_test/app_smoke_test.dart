import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/core/router/app_router.dart';
import 'package:repairapp/core/theme/app_colors.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App boots without throwing', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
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
    expect(tester.takeException(), isNull);
  });
}
