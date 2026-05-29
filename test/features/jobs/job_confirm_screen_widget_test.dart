// JobConfirmScreen widget test — pumps the confirm screen with the job
// provider overridden. Asserts loading, not-found and loaded (prompt + the two
// action buttons) states render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/jobs/domain/job.dart';
import 'package:repairapp/features/jobs/domain/job_status.dart';
import 'package:repairapp/features/jobs/presentation/job_confirm_screen.dart';
import 'package:repairapp/features/jobs/presentation/job_providers.dart';

import '../../support/widget_test_helpers.dart';

const _customer = AppUser(
  uid: 'cu',
  email: 'cu@x.com',
  role: UserRole.customer,
  displayName: 'Cust',
);

Job _job() => Job(
  id: 'j1',
  postId: 'p1',
  customerUid: 'cu',
  mechanicUid: 'mech',
  title: 'Screen swap',
  agreedPrice: 100,
  status: JobStatus.inProgress,
  customerConfirmedDone: false,
  mechanicConfirmedDone: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const JobConfirmScreen(jobId: 'j1'),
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
        authStateProvider.overrideWith((_) => Stream.value(_customer)),
        jobByIdProvider('j1').overrideWith((_) => const Stream.empty()),
      ]),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('null job renders "Job not found"', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_customer)),
        jobByIdProvider('j1').overrideWith((_) => Stream.value(null)),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Job not found'), findsOneWidget);
  });

  testWidgets('loaded job renders the confirm prompt + both action buttons', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_customer)),
        jobByIdProvider('j1').overrideWith((_) => Stream.value(_job())),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Mark this job as done?'), findsOneWidget);
    expect(find.text('Confirm done'), findsOneWidget);
    expect(find.text('Not yet'), findsOneWidget);
  });
}
