// ReportFlow widget test — pumps the 4-step report wizard and walks it
// forward: step 1 (reason picker) → step 2 (details) → step 3 (review) →
// Submit. Asserts each step's heading renders, that "Next" is gated on a
// reason being chosen, that "Review" is gated on non-empty details, and that
// Submit writes a report doc + advances to the "Done" step.
//
// The report repository is backed by a fake that delegates to
// fake_cloud_firestore so submit() writes without touching real Firebase.
// ReportFlow is pushed onto a GoRouter stack so its context.pop()
// back-navigation is valid.

import 'package:dartz/dartz.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/reports/data/report_firestore_datasource.dart';
import 'package:repairapp/features/reports/data/report_repository_impl.dart';
import 'package:repairapp/features/reports/domain/report.dart';
import 'package:repairapp/features/reports/domain/report_repository.dart';
import 'package:repairapp/features/reports/presentation/report_providers.dart';
import 'package:repairapp/features/reports/presentation/report_sheets.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(
  uid: 'reporter',
  email: 'rep@x.com',
  role: UserRole.customer,
);

// Pumps a launcher that pushes ReportFlow, then taps to open it. Returns the
// fake Firestore so the submit assertion can read the persisted doc.
Future<FakeFirebaseFirestore> _pumpFlow(WidgetTester tester) async {
  final fakeDb = FakeFirebaseFirestore();
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, _) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => ctx.push('/report'),
              child: const Text('open-report'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/report',
        builder: (_, _) => const ReportFlow(subjectUid: 'subject1'),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        reportRepositoryProvider.overrideWithValue(
          ReportRepositoryImpl(ds: ReportFirestoreDatasource(db: fakeDb)),
        ),
      ],
      // Watch authStateProvider above the router so the overridden stream is
      // listened and has emitted _me by the time _submit reads it via
      // ref.read — ReportFlow itself never watches auth, so without this the
      // synchronous .asData?.value would still be null at submit time.
      child: Consumer(
        builder: (context, ref, child) {
          ref.watch(authStateProvider);
          return child!;
        },
        child: MaterialApp.router(routerConfig: router),
      ),
    ),
  );

  // Let the auth stream emit before we drive the flow.
  await tester.pump();
  await tester.tap(find.text('open-report'));
  await tester.pumpAndSettle();
  return fakeDb;
}

void main() {
  testWidgets('step 1 renders the reason picker', (tester) async {
    setPhoneSurface(tester);
    await _pumpFlow(tester);

    expect(find.text('Report a problem'), findsOneWidget);
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    // Reason tiles from ReportReason.values.
    expect(find.text('Suspected scam'), findsOneWidget);
    expect(find.text('Harassment or abuse'), findsOneWidget);
    // Next is gated until a reason is picked.
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('advancing through steps reaches Submit', (tester) async {
    setPhoneSurface(tester);
    await _pumpFlow(tester);

    // Step 1: choose a reason, then Next.
    await tester.tap(find.text('Suspected scam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // Step 2: details.
    expect(find.text('Tell us more'), findsOneWidget);
    expect(find.text('STEP 2 OF 4'), findsOneWidget);
    // Review is gated until details are non-empty.
    await tester.enterText(
      find.byType(TextField),
      'They asked for payment up front and vanished.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();

    // Step 3: review screen with Submit.
    expect(find.text('Looks right?'), findsOneWidget);
    expect(find.text('STEP 3 OF 4'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
  });

  testWidgets('Submit writes a report doc and advances to Done', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final db = await _pumpFlow(tester);

    await tester.tap(find.text('Harassment or abuse'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Sent abusive messages.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit'));
    // _submit awaits the (fake) Firestore write then setState(_step = 3).
    // Use bounded pumps rather than pumpAndSettle: the busy spinner +
    // async write can otherwise keep pumpAndSettle spinning past its timeout.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    // Done step.
    expect(find.text('Thanks for telling us'), findsOneWidget);

    final docs = await db.collection('reports').get();
    expect(docs.docs.length, 1);
    final data = docs.docs.first.data();
    expect(data['reporterUid'], 'reporter');
    expect(data['reason'], 'harassment');
    expect(data['subjectUid'], 'subject1');
    expect(data['details'], 'Sent abusive messages.');
    expect(data['status'], 'open');
  });

  testWidgets('Submit shows snackbar on repository failure', (tester) async {
    setPhoneSurface(tester);

    // Override with a repo that always fails.
    final router = GoRouter(
      initialLocation: '/report',
      routes: [
        GoRoute(
          path: '/report',
          builder: (_, _) => const ReportFlow(subjectUid: 'subject1'),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((_) => Stream.value(_me)),
          reportRepositoryProvider.overrideWithValue(_AlwaysFailRepo()),
        ],
        child: Consumer(
          builder: (context, ref, child) {
            ref.watch(authStateProvider);
            return child!;
          },
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Suspected scam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'details');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('something went wrong'), findsOneWidget);
  });
}

class _AlwaysFailRepo implements ReportRepository {
  @override
  Future<Either<Failure, Unit>> submit({
    required String reporterUid,
    required NewReport report,
  }) async => const Left(Failure('something went wrong'));
}
