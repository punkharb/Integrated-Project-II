// IntroScreens widget test — pumps the onboarding intro carousel and
// verifies the first page renders + Continue advances to the next page.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/presentation/intro_screens.dart';

import '../../support/widget_test_helpers.dart';

Widget _wrap() {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const IntroScreens()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const Scaffold(body: Text('login-stub')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-stub')),
      ),
    ],
  );
  return ProviderScope(child: MaterialApp.router(routerConfig: router));
}

void main() {
  testWidgets('renders first page title + Continue CTA', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pump();
    expect(find.textContaining("Don't toss it"), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('Continue advances to the next page', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.tap(find.text('Continue'));
    // Wait for the PageView animation to settle.
    await tester.pumpAndSettle();
    expect(find.textContaining('Two sides'), findsOneWidget);
  });
}
