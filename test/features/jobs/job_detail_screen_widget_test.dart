// JobDetailScreen widget test — pumps the screen with the job + auth providers
// overridden. Asserts loading, not-found and loaded states (title, status,
// price, confirm badges, role-gated action button) render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/jobs/domain/job.dart';
import 'package:repairapp/features/jobs/domain/job_status.dart';
import 'package:repairapp/features/jobs/presentation/job_detail_screen.dart';
import 'package:repairapp/features/jobs/presentation/job_providers.dart';
import 'package:repairapp/features/ratings/presentation/ratings_providers.dart';

import '../../support/widget_test_helpers.dart';

const _mechanic = AppUser(
  uid: 'mech',
  email: 'mech@x.com',
  role: UserRole.mechanic,
  displayName: 'Mech',
);

Job _job({JobStatus status = JobStatus.matched}) => Job(
  id: 'j1',
  postId: 'p1',
  customerUid: 'cu',
  mechanicUid: 'mech',
  title: 'Screen swap',
  agreedPrice: 100,
  status: status,
  customerConfirmedDone: false,
  mechanicConfirmedDone: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

// Override hasRatedProvider for a known (jobId, fromUid) pair.
Override _hasRatedOverride({required bool alreadyRated}) => hasRatedProvider((
  jobId: 'j1',
  fromUid: 'mech',
)).overrideWith((_) async => alreadyRated);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const JobDetailScreen(jobId: 'j1'),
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
        authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
        jobByIdProvider('j1').overrideWith((_) => const Stream.empty()),
      ]),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('null job renders "Not found"', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
        jobByIdProvider('j1').overrideWith((_) => Stream.value(null)),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Not found'), findsOneWidget);
  });

  testWidgets(
    'loaded matched job renders title, status, price + "Start work" for mechanic',
    (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        _wrap([
          authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
          jobByIdProvider('j1').overrideWith((_) => Stream.value(_job())),
        ]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Screen swap'), findsOneWidget);
      expect(find.text('Matched'), findsOneWidget);
      expect(find.textContaining('\$100'), findsOneWidget);
      expect(find.text('Customer'), findsOneWidget);
      expect(find.text('Mechanic'), findsOneWidget);
      expect(find.text('Start work'), findsOneWidget);
      expect(find.text('Open chat'), findsOneWidget);
    },
  );

  // ---------------------------------------------------------------------------
  // Rate button — done jobs
  // ---------------------------------------------------------------------------
  testWidgets(
    'done job shows "Rate this job" when the user has not yet rated',
    (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        _wrap([
          authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
          jobByIdProvider(
            'j1',
          ).overrideWith((_) => Stream.value(_job(status: JobStatus.done))),
          _hasRatedOverride(alreadyRated: false),
        ]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Rate this job'), findsOneWidget);
      // Action buttons for other statuses must not appear.
      expect(find.text('Start work'), findsNothing);
      expect(find.text('Confirm done'), findsNothing);
    },
  );

  testWidgets(
    'done job hides "Rate this job" when the user has already rated',
    (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        _wrap([
          authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
          jobByIdProvider(
            'j1',
          ).overrideWith((_) => Stream.value(_job(status: JobStatus.done))),
          _hasRatedOverride(alreadyRated: true),
        ]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Rate this job'), findsNothing);
    },
  );
}
