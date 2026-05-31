// End-to-end multi-actor flow exercising the full state machine:
//   customer publishes post → mechanic accepts → mechanic starts work →
//   both confirm done → customer rates mechanic.
//
// Drives the real repository implementations against the Firebase Local
// Emulator Suite (auth :9099, firestore :8080). Run with:
//
//   firebase emulators:start --only auth,firestore        # terminal 1
//   flutter test integration_test/e2e_post_job_flow_test.dart \
//     --dart-define=USE_FIREBASE_EMULATOR=true \
//     -d emulator-5554                                    # terminal 2
//
// Setup is idempotent — re-running the test clears its own seeded data
// before each run so the assertions remain deterministic.
//
// Closes the last 2026-05-27 audit row (R5 / Correctness / Integration tests).

import 'dart:io' show HttpClient, HttpClientRequest;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/jobs/data/job_repository_impl.dart';
import 'package:repairapp/features/jobs/presentation/job_detail_screen.dart';
import 'package:repairapp/features/posts/data/post_repository_impl.dart';
import 'package:repairapp/features/posts/domain/post_repository.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';
import 'package:repairapp/features/ratings/data/rating_firestore_datasource.dart';
import 'package:repairapp/firebase_options.dart';
import 'package:repairapp/main.dart' as app;

// Stable, namespaced UIDs / emails so re-runs are deterministic. Real
// emulator Auth UIDs are generated, so we sign up with these emails and
// resolve the actual uid via `currentUser.uid` after sign-in.
const _customerEmail = 'e2e-customer@refix.test';
const _mechanicEmail = 'e2e-mechanic@refix.test';
const _password = 'e2e_password_42!';

late String _customerUid;
late String _mechanicUid;
late FirebaseAuth _auth;
late FirebaseFirestore _db;

/// Hostname for the emulator REST admin endpoints. Mirrors the runtime
/// hostname used by `useFirebaseEmulatorsIfConfigured` in `lib/main.dart`.
String get _emulatorHost =>
    (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
    ? '10.0.2.2'
    : 'localhost';

Future<void> _emulatorDelete(Uri uri) async {
  final client = HttpClient();
  try {
    final HttpClientRequest req = await client.deleteUrl(uri);
    final res = await req.close();
    // Drain so the connection releases.
    await res.drain<void>();
  } finally {
    client.close(force: true);
  }
}

/// Wipes the Firestore + Auth emulators between runs. Uses each emulator's
/// admin REST endpoint, which bypasses security rules — necessary because
/// `jobs` and `ratings` security rules deny client deletes by design.
Future<void> _resetEmulators() async {
  const project = 'integrated-project-ii-group-iv';
  await _emulatorDelete(
    Uri.parse(
      'http://$_emulatorHost:8080/emulator/v1/projects/$project/databases/(default)/documents',
    ),
  );
  await _emulatorDelete(
    Uri.parse(
      'http://$_emulatorHost:9099/emulator/v1/projects/$project/accounts',
    ),
  );
}

Future<String> _signUpOrSignIn(String email, String password) async {
  try {
    final c = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return c.user!.uid;
  } on FirebaseAuthException catch (e) {
    if (e.code == 'email-already-in-use') {
      final c = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return c.user!.uid;
    }
    rethrow;
  }
}

Future<void> _signInAs(String email) async {
  await _auth.signOut();
  await _auth.signInWithEmailAndPassword(email: email, password: _password);
}

Future<void> _seedUserDoc(
  String uid, {
  required String role,
  required String displayName,
}) async {
  await _db.collection('users').doc(uid).set({
    'uid': uid,
    'email': role == 'customer' ? _customerEmail : _mechanicEmail,
    'role': role,
    'displayName': displayName,
    'city': 'BKK',
    'bio': 'e2e seed',
    'avatarId': 'food',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await app.useFirebaseEmulatorsIfConfigured();
    _auth = FirebaseAuth.instance;
    _db = FirebaseFirestore.instance;

    // Wipe state from prior runs before provisioning users. Uses the
    // emulator admin REST endpoints (bypasses rules).
    await _resetEmulators();

    // Provision both actors on the auth emulator.
    _customerUid = await _signUpOrSignIn(_customerEmail, _password);
    _mechanicUid = await _signUpOrSignIn(_mechanicEmail, _password);

    // Seed their /users docs so repo + rule reads succeed.
    await _signInAs(_customerEmail);
    await _seedUserDoc(_customerUid, role: 'customer', displayName: 'Mira');
    await _signInAs(_mechanicEmail);
    await _seedUserDoc(_mechanicUid, role: 'mechanic', displayName: 'Theo');
  });

  testWidgets('customer publishes → mechanic accepts → both confirm → rating', (
    tester,
  ) async {
    final postRepo = PostRepositoryImpl();
    final jobRepo = JobRepositoryImpl();
    final ratings = RatingFirestoreDatasource();

    // ─── Step 1: customer publishes a post ─────────────────────────────────
    await _signInAs(_customerEmail);
    final draft = NewPostDraft(
      title: 'iPhone 12 — cracked screen',
      description: 'Dropped on tile. Touch still works.',
      category: PostCategory.repair,
      tagId: 'phone',
      photos: const [],
      priceMin: 80,
      priceMax: 120,
      city: 'BKK',
    );
    final createRes = await postRepo.createPost(draft);
    expect(
      createRes.isRight(),
      isTrue,
      reason: 'createPost should succeed, got: $createRes',
    );
    final post = createRes.getOrElse(() => throw StateError('unreachable'));
    expect(post.ownerUid, _customerUid);
    expect(post.status, PostStatus.open);

    final postDoc = await _db.collection('posts').doc(post.id).get();
    expect(postDoc.exists, isTrue);
    expect(postDoc.data()!['status'], 'open');
    expect(postDoc.data()!['ownerUid'], _customerUid);

    // ─── Step 2: mechanic atomically accepts the post and creates the job ────
    await _signInAs(_mechanicEmail);
    final acceptRes = await postRepo.acceptAndCreateJob(
      postId: post.id,
      mechanicUid: _mechanicUid,
      customerUid: _customerUid,
      title: post.title,
      agreedPrice: 100,
    );
    expect(
      acceptRes.isRight(),
      isTrue,
      reason: 'acceptAndCreateJob should succeed, got: $acceptRes',
    );

    // Retrieve the atomically-created job to continue the flow.
    final jobSnap = await _db
        .collection('jobs')
        .where('postId', isEqualTo: post.id)
        .limit(1)
        .get();
    expect(
      jobSnap.docs,
      isNotEmpty,
      reason: 'job should have been created atomically',
    );
    final jobId = jobSnap.docs.first.id;
    final jobData = jobSnap.docs.first.data();
    expect(jobData['status'], 'matched');
    expect(jobData['customerUid'], _customerUid);
    expect(jobData['mechanicUid'], _mechanicUid);

    // ─── Step 3: mechanic starts work (matched → in_progress) ──────────────
    final startRes = await jobRepo.startWork(jobId);
    expect(startRes.isRight(), isTrue);
    final afterStart = await _db.collection('jobs').doc(jobId).get();
    expect(afterStart.data()!['status'], 'in_progress');

    // ─── Step 4a: mechanic confirms done ───────────────────────────────────
    final mechConfirmRes = await jobRepo.confirmDone(
      id: jobId,
      isCustomer: false,
    );
    expect(mechConfirmRes.isRight(), isTrue);
    final afterMechConfirm = await _db.collection('jobs').doc(jobId).get();
    expect(afterMechConfirm.data()!['mechanicConfirmedDone'], isTrue);
    expect(
      afterMechConfirm.data()!['status'],
      'in_progress',
      reason: 'job stays in_progress until BOTH parties confirm',
    );

    // ─── UI smoke: pump JobDetailScreen as the mechanic; verify it renders
    // the seeded job. Catches contract drift between Firestore schema and
    // the screen's stream consumption.
    await _pumpJobDetail(tester, jobId);
    expect(find.text(post.title), findsOneWidget);
    expect(find.textContaining(r'$100'), findsWidgets);
    expect(find.text('Mechanic'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);

    // ─── Step 4b: customer confirms done → job transitions to done ─────────
    await _signInAs(_customerEmail);
    final custConfirmRes = await jobRepo.confirmDone(
      id: jobId,
      isCustomer: true,
    );
    expect(custConfirmRes.isRight(), isTrue);
    final afterCustConfirm = await _db.collection('jobs').doc(jobId).get();
    expect(afterCustConfirm.data()!['customerConfirmedDone'], isTrue);
    expect(
      afterCustConfirm.data()!['status'],
      'done',
      reason: 'job should auto-flip to done once both parties confirm',
    );

    // ─── Step 5: customer rates the mechanic ───────────────────────────────
    await ratings.submit(
      jobId: jobId,
      fromUid: _customerUid,
      toUid: _mechanicUid,
      stars: 5,
      comment: 'Quick, neat work.',
      tags: const ['fast', 'on_time'],
    );
    final ratingSnap = await _db
        .collection('ratings')
        .where('jobId', isEqualTo: jobId)
        .where('fromUid', isEqualTo: _customerUid)
        .get();
    expect(ratingSnap.docs.length, 1);
    expect(ratingSnap.docs.single.data()['stars'], 5);
    expect(ratingSnap.docs.single.data()['toUid'], _mechanicUid);
  });

  // ───────────────────────────────────────────────────────────────────────
  // Negative rules tests for the hardened posts/{postId} update rule.
  //
  // These exercise the REAL firestore.rules loaded into the emulator from
  // firebase.json. Each asserts a write is rejected with permission-denied,
  // proving the R1 hardening actually closes the holes (not open test mode).
  //
  // We seed a fresh open post directly via the owner (a normal client write
  // that the rule permits), then attempt the illegal updates.
  // ───────────────────────────────────────────────────────────────────────

  /// Creates a fresh open post owned by the customer and returns its id.
  /// Uses the public PostRepository path (rule-permitted owner create).
  Future<String> seedOpenPost(PostRepository repo) async {
    await _signInAs(_customerEmail);
    final res = await repo.createPost(
      NewPostDraft(
        title: 'Negative-test post',
        description: 'Seed for rules regression.',
        category: PostCategory.repair,
        tagId: 'phone',
        photos: const [],
        priceMin: 10,
        priceMax: 20,
        city: 'BKK',
      ),
    );
    return res
        .getOrElse(() => throw StateError('seed createPost failed: $res'))
        .id;
  }

  /// Matches [fn] throwing a Firestore permission-denied. Accepts either a
  /// FirebaseException with code 'permission-denied' or the plugin's
  /// PlatformException surfaced with the same code string.
  Future<void> expectPermissionDenied(
    Future<void> Function() fn, {
    required String reason,
  }) async {
    try {
      await fn();
      fail('Expected permission-denied but write succeeded — $reason');
    } catch (e) {
      final msg = e.toString().toLowerCase();
      final code = (e is FirebaseException) ? e.code.toLowerCase() : '';
      expect(
        code == 'permission-denied' || msg.contains('permission-denied'),
        isTrue,
        reason: 'Expected permission-denied, got: $e — $reason',
      );
    }
  }

  testWidgets(
    '(a) third-party (not owner, not matched mechanic) cannot update a post',
    (tester) async {
      // The mechanic is an authed user who is NOT the owner of this post and
      // — because the post stays open and is never accepted here — NOT the
      // matchedMechanicUid either. The hole the fix closes.
      final postRepo = PostRepositoryImpl();
      final postId = await seedOpenPost(postRepo);

      await _signInAs(_mechanicEmail);
      await expectPermissionDenied(
        () => _db.collection('posts').doc(postId).update({
          'title': 'hijacked by a stranger',
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        reason:
            'a non-owner, non-matched-mechanic must not edit an arbitrary post',
      );

      // Sanity: the title is unchanged in the store.
      final after = await _db.collection('posts').doc(postId).get();
      expect(after.data()!['title'], 'Negative-test post');
      expect(after.data()!['ownerUid'], _customerUid);
    },
  );

  testWidgets(
    '(b) matched mechanic cannot change non-status fields (title / priceMax)',
    (tester) async {
      final postRepo = PostRepositoryImpl();
      final postId = await seedOpenPost(postRepo);

      // Mechanic legitimately accepts → becomes matchedMechanicUid. This write
      // is rule-permitted (open→matched + matchedMechanicUid + updatedAt only).
      await _signInAs(_mechanicEmail);
      final acceptRes = await postRepo.acceptAndCreateJob(
        postId: postId,
        mechanicUid: _mechanicUid,
        customerUid: _customerUid,
        title: 'Negative-test post',
        agreedPrice: 10,
      );
      expect(
        acceptRes.isRight(),
        isTrue,
        reason: 'legit accept should pass under the new rule, got: $acceptRes',
      );

      // Now the matched mechanic tries to edit a field they have no business
      // touching. The High fix: matched mechanic = status + updatedAt ONLY.
      await expectPermissionDenied(
        () => _db.collection('posts').doc(postId).update({
          'title': 'mechanic-renamed',
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        reason: 'matched mechanic must not edit title',
      );
      await expectPermissionDenied(
        () => _db.collection('posts').doc(postId).update({
          'priceMax': 9999,
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        reason: 'matched mechanic must not edit priceMax',
      );

      // Positive control: the matched mechanic CAN move status + updatedAt.
      await _db.collection('posts').doc(postId).update({
        'status': PostStatus.inProgress.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final after = await _db.collection('posts').doc(postId).get();
      expect(after.data()!['status'], PostStatus.inProgress.id);
      expect(after.data()!['title'], 'Negative-test post');
    },
  );

  testWidgets('(c) owner cannot mutate immutable ownerUid / createdAt', (
    tester,
  ) async {
    final postRepo = PostRepositoryImpl();
    final postId = await seedOpenPost(postRepo);

    // Even the owner — who has "full edit" — must not break immutability.
    await _signInAs(_customerEmail);

    await expectPermissionDenied(
      () => _db.collection('posts').doc(postId).update({
        'ownerUid': _mechanicUid, // attempt to transfer ownership
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      reason: 'ownerUid is immutable on update',
    );

    await expectPermissionDenied(
      () => _db.collection('posts').doc(postId).update({
        'createdAt':
            FieldValue.serverTimestamp(), // attempt to rewrite createdAt
      }),
      reason: 'createdAt is immutable on update',
    );

    // Positive control: the owner CAN edit a normal field.
    await _db.collection('posts').doc(postId).update({
      'title': 'owner-edited title',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final after = await _db.collection('posts').doc(postId).get();
    expect(after.data()!['title'], 'owner-edited title');
    expect(after.data()!['ownerUid'], _customerUid);
  });
}

Future<void> _pumpJobDetail(WidgetTester tester, String jobId) async {
  // Pump a minimal MaterialApp around JobDetailScreen with no provider
  // overrides — real repos talk to the emulator. authStateProvider is
  // overridden to short-circuit the auth stream to the currently-signed-in
  // FirebaseAuth user so the screen knows isMechanic/isCustomer.
  final me = FirebaseAuth.instance.currentUser!;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith(
          (_) => Stream.value(
            AppUser(
              uid: me.uid,
              email: me.email ?? '',
              role: me.uid == _customerUid
                  ? UserRole.customer
                  : UserRole.mechanic,
              displayName: me.uid == _customerUid ? 'Mira' : 'Theo',
            ),
          ),
        ),
      ],
      child: MaterialApp(home: JobDetailScreen(jobId: jobId)),
    ),
  );
  // Let the Firestore stream emit at least once.
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pump(const Duration(milliseconds: 400));
}
