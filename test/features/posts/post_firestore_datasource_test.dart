// PostFirestoreDatasource unit tests.
//
// Uses fake_cloud_firestore so the transaction logic in acceptAndCreateJob
// executes against a real (in-memory) Firestore implementation. This covers
// the race-condition guard that the repository-impl mock tests cannot reach:
// when two mechanics accept the same post concurrently, the second transaction
// reads the already-matched post and must throw StateError.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/posts/data/post_firestore_datasource.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';

Future<String> _seedOpenPost(FakeFirebaseFirestore db) async {
  final ref = db.collection('posts').doc();
  await ref.set({
    'ownerUid': 'customer-1',
    'title': 'Fix my phone',
    'status': PostStatus.open.id,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
  return ref.id;
}

void main() {
  group('PostFirestoreDatasource.acceptAndCreateJob', () {
    late FakeFirebaseFirestore db;
    late PostFirestoreDatasource ds;

    setUp(() {
      db = FakeFirebaseFirestore();
      ds = PostFirestoreDatasource(db: db);
    });

    test('transitions post to matched and creates job doc', () async {
      final postId = await _seedOpenPost(db);

      await ds.acceptAndCreateJob(
        postId: postId,
        mechanicUid: 'mech-1',
        customerUid: 'customer-1',
        title: 'Fix my phone',
        agreedPrice: 150,
      );

      final postSnap = await db.collection('posts').doc(postId).get();
      expect(postSnap.data()!['status'], PostStatus.matched.id);
      expect(postSnap.data()!['matchedMechanicUid'], 'mech-1');

      final jobsSnap = await db
          .collection('jobs')
          .where('postId', isEqualTo: postId)
          .get();
      expect(jobsSnap.docs, hasLength(1));
      final job = jobsSnap.docs.first.data();
      expect(job['mechanicUid'], 'mech-1');
      expect(job['customerUid'], 'customer-1');
      expect(job['agreedPrice'], 150);
      expect(job['status'], 'matched');
    });

    test(
      'throws StateError when post is already matched (concurrent accept)',
      () async {
        final postId = await _seedOpenPost(db);

        // First mechanic accepts successfully.
        await ds.acceptAndCreateJob(
          postId: postId,
          mechanicUid: 'mech-1',
          customerUid: 'customer-1',
          title: 'Fix my phone',
          agreedPrice: 150,
        );

        // Second mechanic's attempt: post is now 'matched', must be rejected.
        expect(
          () => ds.acceptAndCreateJob(
            postId: postId,
            mechanicUid: 'mech-2',
            customerUid: 'customer-1',
            title: 'Fix my phone',
            agreedPrice: 120,
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('no longer open'),
            ),
          ),
        );
      },
    );

    test('only one job doc is created even when called twice', () async {
      final postId = await _seedOpenPost(db);

      await ds.acceptAndCreateJob(
        postId: postId,
        mechanicUid: 'mech-1',
        customerUid: 'customer-1',
        title: 'Fix my phone',
        agreedPrice: 150,
      );

      // Second call is expected to throw — swallow the error.
      try {
        await ds.acceptAndCreateJob(
          postId: postId,
          mechanicUid: 'mech-2',
          customerUid: 'customer-1',
          title: 'Fix my phone',
          agreedPrice: 120,
        );
      } catch (_) {}

      final jobsSnap = await db
          .collection('jobs')
          .where('postId', isEqualTo: postId)
          .get();
      expect(
        jobsSnap.docs,
        hasLength(1),
        reason: 'only the first mechanic should have a job doc',
      );
      expect(jobsSnap.docs.first.data()['mechanicUid'], 'mech-1');
    });
  });
}
