// Unit tests for RatingRepositoryImpl.
// Uses fake_cloud_firestore so the tests hit a real Firestore API surface
// without touching real Firebase — same pattern as job_repository_impl_test.

import 'package:dartz/dartz.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/ratings/data/rating_firestore_datasource.dart';
import 'package:repairapp/features/ratings/data/rating_repository_impl.dart';

void main() {
  late FakeFirebaseFirestore fakeDb;
  late RatingRepositoryImpl repo;

  setUp(() {
    fakeDb = FakeFirebaseFirestore();
    repo = RatingRepositoryImpl(ds: RatingFirestoreDatasource(db: fakeDb));
  });

  // ---------------------------------------------------------------------------
  // submit
  // ---------------------------------------------------------------------------
  group('submit', () {
    test('returns Right(unit) and writes one ratings doc', () async {
      final result = await repo.submit(
        jobId: 'j1',
        fromUid: 'u1',
        toUid: 'u2',
        stars: 4,
        comment: 'Good work',
        tags: ['on_time'],
      );

      expect(result, const Right(unit));

      final docs = await fakeDb.collection('ratings').get();
      expect(docs.docs.length, 1);
      final data = docs.docs.first.data();
      expect(data['jobId'], 'j1');
      expect(data['fromUid'], 'u1');
      expect(data['toUid'], 'u2');
      expect(data['stars'], 4);
      expect(data['comment'], 'Good work');
      expect((data['tags'] as List).contains('on_time'), isTrue);
    });

    test('trims whitespace from comment before storing', () async {
      await repo.submit(
        jobId: 'j1',
        fromUid: 'u1',
        toUid: 'u2',
        stars: 5,
        comment: '  great  ',
      );
      final docs = await fakeDb.collection('ratings').get();
      expect(docs.docs.first.data()['comment'], 'great');
    });

    test('defaults tags to empty list', () async {
      await repo.submit(
        jobId: 'j1',
        fromUid: 'u1',
        toUid: 'u2',
        stars: 3,
        comment: '',
      );
      final docs = await fakeDb.collection('ratings').get();
      expect(docs.docs.first.data()['tags'], isEmpty);
    });
  });

  // ---------------------------------------------------------------------------
  // hasRated
  // ---------------------------------------------------------------------------
  group('hasRated', () {
    test('returns Right(false) when no rating exists', () async {
      final result = await repo.hasRated(jobId: 'j1', fromUid: 'u1');
      expect(result, const Right(false));
    });

    test(
      'returns Right(true) after a rating is submitted for that job+from',
      () async {
        await repo.submit(
          jobId: 'j1',
          fromUid: 'u1',
          toUid: 'u2',
          stars: 5,
          comment: '',
        );
        final result = await repo.hasRated(jobId: 'j1', fromUid: 'u1');
        expect(result, const Right(true));
      },
    );

    test(
      'returns Right(false) for a different fromUid on the same job',
      () async {
        await repo.submit(
          jobId: 'j1',
          fromUid: 'u1',
          toUid: 'u2',
          stars: 5,
          comment: '',
        );
        final result = await repo.hasRated(jobId: 'j1', fromUid: 'u2');
        expect(result, const Right(false));
      },
    );

    test(
      'returns Right(false) for a different jobId from the same user',
      () async {
        await repo.submit(
          jobId: 'j1',
          fromUid: 'u1',
          toUid: 'u2',
          stars: 5,
          comment: '',
        );
        final result = await repo.hasRated(jobId: 'j2', fromUid: 'u1');
        expect(result, const Right(false));
      },
    );
  });

  // ---------------------------------------------------------------------------
  // watchForUid
  // ---------------------------------------------------------------------------
  group('watchForUid', () {
    test('emits an empty list when no ratings exist', () {
      expect(repo.watchForUid('u2'), emits(isEmpty));
    });

    test('emits the submitted rating for the correct toUid', () async {
      await repo.submit(
        jobId: 'j1',
        fromUid: 'u1',
        toUid: 'u2',
        stars: 3,
        comment: 'ok',
        tags: ['friendly'],
      );
      final list = await repo.watchForUid('u2').first;
      expect(list.length, 1);
      expect(list.first.toUid, 'u2');
      expect(list.first.stars, 3);
      expect(list.first.tags, contains('friendly'));
    });

    test('does not include ratings addressed to a different uid', () async {
      await repo.submit(
        jobId: 'j1',
        fromUid: 'u1',
        toUid: 'u2',
        stars: 5,
        comment: '',
      );
      expect(repo.watchForUid('u1'), emits(isEmpty));
    });
  });
}
