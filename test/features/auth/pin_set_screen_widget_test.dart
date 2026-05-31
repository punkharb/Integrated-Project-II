// PinSetScreen widget test — pumps the screen with a stub GoRouter so the
// 6-digit completion path that calls `context.go(...)` survives.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/presentation/onboarding_controller.dart';
import 'package:repairapp/features/auth/presentation/pin_set_screen.dart';

import '../../support/widget_test_helpers.dart';

Widget _wrap() {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const PinSetScreen()),
      GoRoute(
        path: '/onboarding/role',
        builder: (_, _) => const Scaffold(body: Text('role-stub')),
      ),
      GoRoute(
        path: '/onboarding/pin-confirm',
        builder: (_, _) => const Scaffold(body: Text('confirm-stub')),
      ),
    ],
  );
  return ProviderScope(child: MaterialApp.router(routerConfig: router));
}

void main() {
  testWidgets('back arrow navigates to /onboarding/role', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('role-stub'), findsOneWidget);
  });

  testWidgets('renders title, subtitle, and 0 of 6 indicator', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pump();
    expect(find.text('Set a 6-digit PIN'), findsOneWidget);
    expect(find.text('0 of 6'), findsOneWidget);
  });

  testWidgets('tapping digits advances the entry counter', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.tap(find.text('1'));
    await tester.pump();
    expect(find.text('1 of 6'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(find.text('2 of 6'), findsOneWidget);
  });

  testWidgets('6 taps writes pin into onboarding controller', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const PinSetScreen()),
        GoRoute(
          path: '/onboarding/pin-confirm',
          builder: (_, _) => const Scaffold(body: Text('confirm-stub')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    for (final d in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    // The screen schedules a 200ms delayed go() after the 6th digit — let
    // that timer fire so the framework's invariant check passes.
    await tester.pump(const Duration(milliseconds: 250));
    // Onboarding controller should now hold the 6-digit PIN.
    final draft = container.read(onboardingControllerProvider);
    expect(draft.pin, '123456');
  });
}
