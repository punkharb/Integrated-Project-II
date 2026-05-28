// MyJobsScreen widget test — pumps the screen with auth + jobs providers
// overridden to controlled fixtures and asserts empty/loaded states render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/jobs/domain/job.dart';
import 'package:repairapp/features/jobs/domain/job_status.dart';
import 'package:repairapp/features/jobs/presentation/job_providers.dart';
import 'package:repairapp/features/jobs/presentation/my_jobs_screen.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(uid: 'me', email: 'me@x.com', role: UserRole.mechanic);

Job _job(String id, {String title = 'Repair phone'}) => Job(
  id: id,
  postId: 'p$id',
  customerUid: 'cu',
  mechanicUid: 'me',
  title: title,
  agreedPrice: 100,
  status: JobStatus.matched,
  customerConfirmedDone: false,
  mechanicConfirmedDone: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const MyJobsScreen()),
      GoRoute(
        path: '/job/:id',
        builder: (_, state) =>
            Scaffold(body: Text('job-${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/chats',
        builder: (_, _) => const Scaffold(body: Text('chats')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('profile')),
      ),
      GoRoute(
        path: '/post/new',
        builder: (_, _) => const Scaffold(body: Text('new-post')),
      ),
      GoRoute(
        path: '/eco/leaderboard',
        builder: (_, _) => const Scaffold(body: Text('lb')),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('empty state renders "No jobs yet."', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        myJobsProvider('me').overrideWith((_) => Stream.value(<Job>[])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No jobs yet.'), findsOneWidget);
  });

  testWidgets('loaded state lists job titles + agreed price', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        myJobsProvider(
          'me',
        ).overrideWith((_) => Stream.value([_job('j1', title: 'Screen swap')])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Screen swap'), findsOneWidget);
    expect(find.textContaining('\$100'), findsOneWidget);
    expect(find.textContaining('Matched'), findsOneWidget);
  });

  testWidgets('tapping job tile navigates to /job/:id', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        myJobsProvider(
          'me',
        ).overrideWith((_) => Stream.value([_job('j7', title: 'Tap me')])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Tap me'));
    await tester.pumpAndSettle();
    expect(find.text('job-j7'), findsOneWidget);
  });

  testWidgets('signed-out state renders fallback', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([authStateProvider.overrideWith((_) => Stream.value(null))]),
    );
    await tester.pump();
    expect(find.text('Sign in to see jobs'), findsOneWidget);
  });
}
