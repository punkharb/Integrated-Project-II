// BadgesScreen widget test.
//
// Pumps the screen with auth + profile + eco providers overridden. We use
// stable provider symbols (ecoForUidProvider, profileByUidProvider,
// authStateProvider) — overriding them targets Stream B's compute layer
// without forcing this test to touch any of the eco repository internals
// that the parallel stream owns.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/eco/presentation/eco_controller.dart';
import 'package:repairapp/features/profile/domain/badges.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/presentation/badges_screen.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(
  uid: 'me',
  email: 'me@x.com',
  role: UserRole.customer,
  displayName: 'Me',
);

const _profile = Profile(
  uid: 'me',
  displayName: 'Me',
  email: 'me@x.com',
  avatarId: 'food',
  city: 'BKK',
  bio: 'hi',
  role: UserRole.customer,
  avgRating: 0,
  ratingCount: 0,
);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (_, _) => const BadgesScreen())],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('renders Badges header + total badge count', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        profileByUidProvider('me').overrideWith((_) => Stream.value(_profile)),
        ecoForUidProvider(
          'me',
        ).overrideWith((_) => Stream.value(EcoSummary.empty)),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Badges'), findsOneWidget);
    expect(
      find.textContaining('of ${kAllBadgesByRarity.length} unlocked'),
      findsOneWidget,
    );
  });

  testWidgets('unsigned state renders sign-in fallback', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([authStateProvider.overrideWith((_) => Stream.value(null))]),
    );
    await tester.pump();
    expect(find.text('Sign in'), findsOneWidget);
  });
}
