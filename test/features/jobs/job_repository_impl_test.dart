// JobRepositoryImpl unit tests.
//
// Stubs JobFirestoreDatasource via mocktail and asserts every public method
// maps to Either<Failure, T> correctly for both success and failure paths.

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/features/jobs/data/job_firestore_datasource.dart';
import 'package:repairapp/features/jobs/data/job_repository_impl.dart';
import 'package:repairapp/features/jobs/domain/job.dart';
import 'package:repairapp/features/jobs/domain/job_status.dart';

class _MockDs extends Mock implements JobFirestoreDatasource {}

Job _job(String id, JobStatus s) => Job(
  id: id,
  postId: 'p1',
  customerUid: 'cu',
  mechanicUid: 'mu',
  title: 't',
  agreedPrice: 50,
  status: s,
  customerConfirmedDone: false,
  mechanicConfirmedDone: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late _MockDs ds;
  late JobRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(JobStatus.matched);
  });

  setUp(() {
    ds = _MockDs();
    repo = JobRepositoryImpl(ds: ds);
  });

  group('watchers pass through', () {
    test('watchMyJobs forwards uid', () {
      when(
        () => ds.watchMyJobs('u1'),
      ).thenAnswer((_) => Stream.value([_job('j1', JobStatus.matched)]));
      repo.watchMyJobs('u1');
      verify(() => ds.watchMyJobs('u1')).called(1);
    });

    test('watchJob forwards id', () {
      when(
        () => ds.watchJob('j1'),
      ).thenAnswer((_) => Stream.value(_job('j1', JobStatus.matched)));
      repo.watchJob('j1');
      verify(() => ds.watchJob('j1')).called(1);
    });
  });

  group('startWork', () {
    test('updates status to inProgress on success', () async {
      when(
        () => ds.updateStatus('j1', JobStatus.inProgress),
      ).thenAnswer((_) async {});
      final res = await repo.startWork('j1');
      expect(res, const Right<dynamic, Unit>(unit));
    });

    test('left on failure', () async {
      when(() => ds.updateStatus(any(), any())).thenThrow(Exception('x'));
      final res = await repo.startWork('j1');
      expect(res.isLeft(), true);
    });
  });

  group('confirmDone', () {
    test('right on success', () async {
      when(
        () => ds.confirmDone(id: 'j1', isCustomer: true),
      ).thenAnswer((_) async {});
      final res = await repo.confirmDone(id: 'j1', isCustomer: true);
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(
        () => ds.confirmDone(
          id: any(named: 'id'),
          isCustomer: any(named: 'isCustomer'),
        ),
      ).thenThrow(Exception('x'));
      final res = await repo.confirmDone(id: 'j1', isCustomer: false);
      expect(res.isLeft(), true);
    });
  });

  group('cancel', () {
    test('updates status to cancelled', () async {
      when(
        () => ds.updateStatus('j1', JobStatus.cancelled),
      ).thenAnswer((_) async {});
      final res = await repo.cancel('j1');
      expect(res.isRight(), true);
      verify(() => ds.updateStatus('j1', JobStatus.cancelled)).called(1);
    });

    test('left on failure', () async {
      when(() => ds.updateStatus(any(), any())).thenThrow(Exception('x'));
      final res = await repo.cancel('j1');
      expect(res.isLeft(), true);
    });
  });

  group('createFromMatch', () {
    test('right with created job on success', () async {
      when(
        () => ds.create(
          postId: 'p1',
          customerUid: 'cu',
          mechanicUid: 'mu',
          title: 't',
          agreedPrice: 50,
        ),
      ).thenAnswer((_) async => _job('new', JobStatus.matched));
      final res = await repo.createFromMatch(
        postId: 'p1',
        customerUid: 'cu',
        mechanicUid: 'mu',
        title: 't',
        agreedPrice: 50,
      );
      expect(res.isRight(), true);
      expect(res.getOrElse(() => _job('x', JobStatus.cancelled)).id, 'new');
    });

    test('left on failure', () async {
      when(
        () => ds.create(
          postId: any(named: 'postId'),
          customerUid: any(named: 'customerUid'),
          mechanicUid: any(named: 'mechanicUid'),
          title: any(named: 'title'),
          agreedPrice: any(named: 'agreedPrice'),
        ),
      ).thenThrow(Exception('boom'));
      final res = await repo.createFromMatch(
        postId: 'p1',
        customerUid: 'cu',
        mechanicUid: 'mu',
        title: 't',
        agreedPrice: 50,
      );
      expect(res.isLeft(), true);
    });
  });

  group('updateStatus', () {
    test('right on success', () async {
      when(
        () => ds.updateStatus('j1', JobStatus.done),
      ).thenAnswer((_) async {});
      final res = await repo.updateStatus('j1', JobStatus.done);
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(() => ds.updateStatus(any(), any())).thenThrow(Exception('x'));
      final res = await repo.updateStatus('j1', JobStatus.done);
      expect(res.isLeft(), true);
    });
  });

  group('latestActiveJobBetween', () {
    test('right with id on success', () async {
      when(
        () => ds.latestActiveJobBetween('a', 'b'),
      ).thenAnswer((_) async => 'j7');
      final res = await repo.latestActiveJobBetween('a', 'b');
      expect(res, const Right<dynamic, String?>('j7'));
    });

    test('right(null) when no active', () async {
      when(
        () => ds.latestActiveJobBetween(any(), any()),
      ).thenAnswer((_) async => null);
      final res = await repo.latestActiveJobBetween('a', 'b');
      expect(res, const Right<dynamic, String?>(null));
    });

    test('left on failure', () async {
      when(
        () => ds.latestActiveJobBetween(any(), any()),
      ).thenThrow(Exception('x'));
      final res = await repo.latestActiveJobBetween('a', 'b');
      expect(res.isLeft(), true);
    });
  });

  group('activeJobsBetween', () {
    test('right on success', () async {
      when(
        () => ds.activeJobsBetween('a', 'b'),
      ).thenAnswer((_) async => [_job('j1', JobStatus.matched)]);
      final res = await repo.activeJobsBetween('a', 'b');
      expect(res.isRight(), true);
      res.fold((_) => fail('expected right'), (jobs) {
        expect(jobs, hasLength(1));
        expect(jobs.first.id, 'j1');
      });
    });

    test('left on failure', () async {
      when(() => ds.activeJobsBetween(any(), any())).thenThrow(Exception('x'));
      final res = await repo.activeJobsBetween('a', 'b');
      expect(res.isLeft(), true);
    });
  });
}
