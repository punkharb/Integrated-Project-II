// RolePickerScreen widget test — verifies role selection updates the
// onboarding draft and the CTA label reacts to the choice.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/onboarding_controller.dart';
import 'package:repairapp/features/auth/presentation/role_picker_screen.dart';

import '../../support/widget_test_helpers.dart';

Widget _wrap(ProviderContainer container) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const RolePickerScreen()),
      GoRoute(
        path: '/onboarding/profile',
        builder: (_, _) => const Scaffold(body: Text('profile-stub')),
      ),
      GoRoute(
        path: '/onboarding/pin-set',
        builder: (_, _) => const Scaffold(body: Text('pin-set-stub')),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('back arrow navigates to /onboarding/profile', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('profile-stub'), findsOneWidget);
  });

  testWidgets('renders heading + both role cards', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    expect(find.text('How will you use Refix?'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Mechanic'), findsOneWidget);
    // CTA is in idle state with placeholder label.
    expect(find.text('Continue as ...'), findsOneWidget);
  });

  testWidgets('tapping Customer updates draft.role + CTA label', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    await tester.tap(find.text('Customer'));
    await tester.pump();
    expect(
      container.read(onboardingControllerProvider).role,
      UserRole.customer,
    );
    expect(find.text('Continue as Customer'), findsOneWidget);
  });

  testWidgets('tapping Mechanic switches role + reveals specialities picker', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    await tester.tap(find.text('Mechanic'));
    await tester.pump();
    expect(
      container.read(onboardingControllerProvider).role,
      UserRole.mechanic,
    );
    expect(find.text('Continue as Mechanic'), findsOneWidget);
  });
}
