// PinConfirmScreen widget test — verifies mismatch handling and
// renders the confirmation title.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/presentation/onboarding_controller.dart';
import 'package:repairapp/features/auth/presentation/pin_confirm_screen.dart';

import '../../support/widget_test_helpers.dart';

Widget _wrap(ProviderContainer container) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const PinConfirmScreen()),
      GoRoute(
        path: '/onboarding/intro',
        builder: (_, _) => const Scaffold(body: Text('intro-stub')),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('renders confirm title + subtitle', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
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
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(onboardingControllerProvider.notifier).setPin('123456');
    await tester.pumpWidget(_wrap(container));
    await tester.pump();

    // Type six DIFFERENT digits.
    for (final d in ['9', '9', '9', '9', '9', '9']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    expect(find.text('PINs do not match. Try again.'), findsOneWidget);
    // The counter text is replaced by the error message when set; the
    // entry has been cleared so re-typing a digit should advance to 1/6.
    await tester.tap(find.text('1'));
    await tester.pump();
    expect(find.text('1 of 6'), findsOneWidget);
  });

  testWidgets('match navigates away (no error shown)', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(onboardingControllerProvider.notifier).setPin('123456');
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    for (final d in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    // Let the 200ms scheduled navigation fire.
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('PINs do not match. Try again.'), findsNothing);
  });
}
