// Focused emulator test for the new `users/{uid}.webauthnCredentialIds`
// Firestore rule (R1 "Web WebAuthn").
//
// The rule (firestore.rules) hardens the existing `users/{uid}` update clause:
//
//   allow update: if isSelf(uid)
//     && (!('webauthnCredentialIds' in ...affectedKeys())
//         || request.resource.data.webauthnCredentialIds is list);
//
// i.e. a user may only write the field on their OWN doc, and only as a list.
//
// Drives the REAL firestore.rules loaded by the emulator from firebase.json
// against the Firestore (:8080) + Auth (:9099) emulators. Run with:
//
//   firebase emulators:exec --only auth,firestore \
//     --project integrated-project-ii-group-iv \
//     "flutter test integration_test/webauthn_rule_test.dart \
//       --dart-define=USE_FIREBASE_EMULATOR=true -d <android-emulator-id>"
//
// Setup is idempotent — resets the emulators before provisioning the actors.

import 'dart:io' show HttpClient, HttpClientRequest;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/firebase_options.dart';
import 'package:repairapp/main.dart' as app;

const _userAEmail = 'webauthn-a@refix.test';
const _userBEmail = 'webauthn-b@refix.test';
const _password = 'webauthn_password_42!';

late String _userAUid;
late String _userBUid;
late FirebaseAuth _auth;
late FirebaseFirestore _db;

String get _emulatorHost =>
    (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
    ? '10.0.2.2'
    : 'localhost';

Future<void> _emulatorDelete(Uri uri) async {
  final client = HttpClient();
  try {
    final HttpClientRequest req = await client.deleteUrl(uri);
    final res = await req.close();
    await res.drain<void>();
  } finally {
    client.close(force: true);
  }
}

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

Future<void> _seedUserDoc(String uid, String email) async {
  await _db.collection('users').doc(uid).set({
    'uid': uid,
    'email': email,
    'role': 'customer',
    'displayName': 'WebAuthn tester',
    'city': 'BKK',
    'bio': 'webauthn rule seed',
    'avatarId': 'food',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

/// Matches [fn] throwing a Firestore permission-denied.
Future<void> _expectPermissionDenied(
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await app.useFirebaseEmulatorsIfConfigured();
    _auth = FirebaseAuth.instance;
    _db = FirebaseFirestore.instance;

    await _resetEmulators();

    _userAUid = await _signUpOrSignIn(_userAEmail, _password);
    _userBUid = await _signUpOrSignIn(_userBEmail, _password);

    await _signInAs(_userAEmail);
    await _seedUserDoc(_userAUid, _userAEmail);
    await _signInAs(_userBEmail);
    await _seedUserDoc(_userBUid, _userBEmail);
  });

  testWidgets(
    'user CAN arrayUnion a credential id onto their OWN webauthnCredentialIds',
    (tester) async {
      await _signInAs(_userAEmail);

      // The exact write `AuthRepositoryImpl.addWebAuthnCredential` performs.
      await _db.collection('users').doc(_userAUid).update({
        'webauthnCredentialIds': FieldValue.arrayUnion(['cred1']),
      });

      final after = await _db.collection('users').doc(_userAUid).get();
      expect(
        (after.data()!['webauthnCredentialIds'] as List).cast<String>(),
        contains('cred1'),
      );

      // A second arrayUnion is idempotent and still rule-permitted (list-typed).
      await _db.collection('users').doc(_userAUid).update({
        'webauthnCredentialIds': FieldValue.arrayUnion(['cred2']),
      });
      final after2 = await _db.collection('users').doc(_userAUid).get();
      final ids = (after2.data()!['webauthnCredentialIds'] as List)
          .cast<String>();
      expect(ids, containsAll(<String>['cred1', 'cred2']));
    },
  );

  testWidgets("user CANNOT write another user's webauthnCredentialIds", (
    tester,
  ) async {
    // Signed in as A, attempt to write B's doc — fails isSelf(uid).
    await _signInAs(_userAEmail);

    await _expectPermissionDenied(
      () => _db.collection('users').doc(_userBUid).update({
        'webauthnCredentialIds': FieldValue.arrayUnion(['hijacked']),
      }),
      reason: 'webauthnCredentialIds is self-only',
    );

    // Sanity: B's field is untouched.
    final after = await _db.collection('users').doc(_userBUid).get();
    final ids = after.data()?['webauthnCredentialIds'];
    expect(
      ids == null || (ids as List).isEmpty,
      isTrue,
      reason: "B's credential list must remain empty after the denied write",
    );
  });

  testWidgets(
    'writing a NON-LIST value to webauthnCredentialIds is denied (own doc)',
    (tester) async {
      await _signInAs(_userAEmail);

      // String instead of list — violates `... is list`.
      await _expectPermissionDenied(
        () => _db.collection('users').doc(_userAUid).update({
          'webauthnCredentialIds': 'not-a-list',
        }),
        reason: 'a string value must be rejected by the `is list` guard',
      );

      // Map instead of list — also rejected.
      await _expectPermissionDenied(
        () => _db.collection('users').doc(_userAUid).update({
          'webauthnCredentialIds': {'bad': true},
        }),
        reason: 'a map value must be rejected by the `is list` guard',
      );

      // The field is still the list value set by the positive test path; the
      // denied writes never mutated it to a scalar.
      final after = await _db.collection('users').doc(_userAUid).get();
      final ids = after.data()?['webauthnCredentialIds'];
      expect(
        ids == null || ids is List,
        isTrue,
        reason: 'denied non-list writes must not corrupt the field type',
      );
    },
  );
}
