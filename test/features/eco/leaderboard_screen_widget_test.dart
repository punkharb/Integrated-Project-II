// LeaderboardScreen widget test — pumps the screen with the leaderboard, auth
// and per-row profile providers overridden. Asserts loading, empty and loaded
// (heading + ranked entries) states render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/eco/domain/leaderboard_entry.dart';
import 'package:repairapp/features/eco/presentation/eco_providers.dart';
import 'package:repairapp/features/eco/presentation/leaderboard_screen.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(
  uid: 'me',
  email: 'me@x.com',
  role: UserRole.customer,
  displayName: 'Me',
);

Profile _profile(String uid) => Profile(
  uid: uid,
  displayName: uid,
  email: '$uid@x.com',
  avatarId: 'food',
  city: 'BKK',
  bio: '',
  role: UserRole.customer,
);

const _entries = [
  LeaderboardEntry(
    uid: 'alice',
    displayName: 'Alice',
    itemsSaved: 5,
    co2SavedKg: 250,
  ),
  LeaderboardEntry(
    uid: 'bob',
    displayName: 'Bob',
    itemsSaved: 3,
    co2SavedKg: 150,
  ),
];

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LeaderboardScreen()),
      GoRoute(
        path: '/profile/:id',
        builder: (_, state) =>
            Scaffold(body: Text('profile-${state.pathParameters['id']}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('loading state shows a progress indicator', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        leaderboardProvider.overrideWith((_) => const Stream.empty()),
      ]),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('empty leaderboard renders the no-completed-posts copy', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        leaderboardProvider.overrideWith(
          (_) => Stream.value(const <LeaderboardEntry>[]),
        ),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No completed posts yet — be the first.'), findsOneWidget);
  });

  testWidgets('loaded leaderboard renders heading + ranked entries', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        leaderboardProvider.overrideWith((_) => Stream.value(_entries)),
        profileByUidProvider(
          'alice',
        ).overrideWith((_) => Stream.value(_profile('alice'))),
        profileByUidProvider(
          'bob',
        ).overrideWith((_) => Stream.value(_profile('bob'))),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // "Leaderboard" appears both as the section heading and the bottom-nav
    // tab label.
    expect(find.text('Leaderboard'), findsWidgets);
    // Names appear in the podium and the rank list.
    expect(find.text('Alice'), findsWidgets);
    expect(find.text('Bob'), findsWidgets);
  });
}
