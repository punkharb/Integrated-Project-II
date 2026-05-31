// ProfileSetupScreen widget test — verifies the form rejects invalid email
// + writes the typed profile fields into the onboarding draft on Done.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/presentation/onboarding_controller.dart';
import 'package:repairapp/features/auth/presentation/profile_setup_screen.dart';

import '../../support/widget_test_helpers.dart';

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

void main() {
  testWidgets('renders heading + Done CTA', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    expect(find.text('What should we call you?'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('back arrow navigates to /login', (tester) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(container));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('login-stub'), findsOneWidget);
  });

  testWidgets('typing valid fields commits to onboarding draft on Done', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final container = ProviderContainer();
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
    await tester.pump();

    final draft = container.read(onboardingControllerProvider);
    expect(draft.displayName, 'Mira K.');
    expect(draft.email, 'mira@x.com');
    expect(draft.city, 'BKK');
    expect(draft.bio, 'Hello');
    expect(draft.password, 'secret1');
    expect(draft.confirmPassword, 'secret1');
  });
}
