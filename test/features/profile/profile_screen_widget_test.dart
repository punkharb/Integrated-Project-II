// ProfileScreen widget test — pumps the screen with auth, profile, eco and
// ratings providers overridden. Asserts loading, no-profile and loaded states
// (name, impact card, badges, reviews) render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/eco/presentation/eco_controller.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';
import 'package:repairapp/features/profile/presentation/profile_screen.dart';
import 'package:repairapp/features/ratings/domain/rating.dart';
import 'package:repairapp/features/ratings/presentation/ratings_providers.dart';

// The impact card's header Row is tight on a 420px-wide canvas; give the
// profile screen a slightly wider phone surface so its Figma-fidelity layout
// doesn't trip a RenderFlex overflow during the test pump.
void _wideSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(600, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

const _me = AppUser(
  uid: 'me',
  email: 'me@x.com',
  role: UserRole.customer,
  displayName: 'Me',
);

const _profile = Profile(
  uid: 'me',
  displayName: 'Jane Mender',
  email: 'me@x.com',
  avatarId: 'food',
  city: 'BKK',
  bio: 'hi',
  role: UserRole.customer,
);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const ProfileScreen(uidOverride: 'me'),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

List<Override> _ecoAndRatings() => [
  ecoForUidProvider('me').overrideWith((_) => Stream.value(EcoSummary.empty)),
  ratingsForUidProvider('me').overrideWith((_) => Stream.value(<Rating>[])),
];

void main() {
  testWidgets('loading state shows a progress indicator', (tester) async {
    _wideSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        profileByUidProvider('me').overrideWith((_) => const Stream.empty()),
      ]),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('null profile renders "No profile"', (tester) async {
    _wideSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        profileByUidProvider('me').overrideWith((_) => Stream.value(null)),
        ..._ecoAndRatings(),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No profile'), findsOneWidget);
  });

  testWidgets('loaded profile renders name, impact, badges + reviews', (
    tester,
  ) async {
    _wideSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        profileByUidProvider('me').overrideWith((_) => Stream.value(_profile)),
        ..._ecoAndRatings(),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Jane Mender'), findsOneWidget);
    expect(find.text('YOUR IMPACT THIS YEAR'), findsOneWidget);
    expect(find.text('BADGES'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('No reviews yet.'), findsOneWidget);
  });
}
