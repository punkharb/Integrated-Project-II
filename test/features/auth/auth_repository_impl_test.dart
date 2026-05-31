// AuthRepositoryImpl unit tests.
//
// Uses firebase_auth_mocks + fake_cloud_firestore so we exercise the real
// repository (including Firestore `users/{uid}` reads/writes) without a
// real backend.

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/data/auth_repository_impl.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() {
    db = FakeFirebaseFirestore();
  });

  group('signInWithEmail', () {
    test(
      'returns Right(AppUser) with profile from Firestore on success',
      () async {
        final auth = MockFirebaseAuth(
          signedIn: true,
          mockUser: MockUser(uid: 'u1', email: 'a@b.com'),
        );
        await db.collection('users').doc('u1').set({
          'email': 'a@b.com',
          'role': 'mechanic',
          'displayName': 'Alex',
          'avatarId': 'cat',
          'city': 'BKK',
          'bio': 'pro',
        });
        final repo = AuthRepositoryImpl(auth: auth, firestore: db);
        final res = await repo.signInWithEmail('a@b.com', 'secret');
        expect(res.isRight(), true);
        res.fold((_) => fail('expected right'), (u) {
          expect(u.uid, 'u1');
          expect(u.role, UserRole.mechanic);
          expect(u.displayName, 'Alex');
          expect(u.city, 'BKK');
        });
      },
    );

    test(
      'returns Right with customer defaults when user doc missing',
      () async {
        final auth = MockFirebaseAuth(
          signedIn: true,
          mockUser: MockUser(uid: 'u1', email: 'a@b.com'),
        );
        final repo = AuthRepositoryImpl(auth: auth, firestore: db);
        final res = await repo.signInWithEmail('a@b.com', 'secret');
        expect(res.isRight(), true);
        res.fold((_) => fail('expected right'), (u) {
          expect(u.role, UserRole.customer);
          expect(u.displayName, '');
        });
      },
    );

    test(
      'signInWithEmail without preset user still produces an Either',
      () async {
        // No MockUser preset: MockFirebaseAuth.signIn returns an empty
        // UserCredential — the repository must not crash, just emit some
        // Either.  We only assert the Either contract here; exact branch is
        // an implementation detail of the mock.
        final auth = MockFirebaseAuth();
        final repo = AuthRepositoryImpl(auth: auth, firestore: db);
        final res = await repo.signInWithEmail('x@y.z', 'p');
        expect(res, isNotNull);
      },
    );
  });

  group('signUpWithProfile', () {
    test('writes user doc with role + specialities for mechanic', () async {
      // firebase_auth_mocks v0.15.2 always rewrites uid with a fresh UUID on
      // createUserWithEmailAndPassword regardless of the configured mockUser.
      // We read the actual uid from auth.currentUser after sign-up.
      final auth = MockFirebaseAuth(signedIn: true);
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      const req = SignupRequest(
        email: 'm@b.com',
        password: 'pass1234',
        displayName: 'M',
        avatarId: 'cat',
        city: 'BKK',
        bio: 'pro',
        role: UserRole.mechanic,
        specialities: ['phone', 'laptop'],
      );
      final res = await repo.signUpWithProfile(req);
      expect(res.isRight(), true);
      final uid = auth.currentUser!.uid;
      final doc = await db.collection('users').doc(uid).get();
      expect(doc.exists, true);
      expect(doc.data()!['role'], 'mechanic');
      expect(doc.data()!['specialities'], ['phone', 'laptop']);
      expect(doc.data()!['displayName'], 'M');
    });

    test('omits specialities for customer signup', () async {
      final auth = MockFirebaseAuth(signedIn: true);
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      const req = SignupRequest(
        email: 'c@b.com',
        password: 'pass1234',
        displayName: 'C',
        avatarId: 'food',
        city: 'BKK',
        bio: '',
        role: UserRole.customer,
      );
      final res = await repo.signUpWithProfile(req);
      expect(res.isRight(), true);
      final uid = auth.currentUser!.uid;
      final doc = await db.collection('users').doc(uid).get();
      expect(doc.data()!.containsKey('specialities'), false);
      expect(doc.data()!['role'], 'customer');
    });
  });

  group('signOut', () {
    test('returns Right(unit)', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1'),
      );
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      final res = await repo.signOut();
      expect(res.isRight(), true);
    });
  });

  group('changePassword', () {
    test('left when not signed in', () async {
      final auth = MockFirebaseAuth(); // signedIn false
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      final res = await repo.changePassword(
        currentPassword: 'old',
        newPassword: 'new',
      );
      expect(res.isLeft(), true);
      res.fold((f) => expect(f.message, 'Not signed in'), (_) {});
    });
  });

  group('createAuthUser', () {
    test('creates Firebase Auth account and returns uid', () async {
      final auth = MockFirebaseAuth(signedIn: true);
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      final res = await repo.createAuthUser('new@x.com', 'pass1234');
      expect(res.isRight(), true);
      res.fold((_) => fail('expected right'), (uid) {
        expect(uid, isNotEmpty);
        expect(auth.currentUser, isNotNull);
      });
    });
  });

  group('writeUserProfile', () {
    test('writes Firestore doc with specialities for mechanic', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'm@b.com'),
      );
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      const req = SignupRequest(
        email: 'm@b.com',
        password: 'pass1234',
        displayName: 'M',
        avatarId: 'cat',
        city: 'BKK',
        bio: 'pro',
        role: UserRole.mechanic,
        specialities: ['phone', 'laptop'],
      );
      final res = await repo.writeUserProfile('u1', req);
      expect(res.isRight(), true);
      final doc = await db.collection('users').doc('u1').get();
      expect(doc.exists, true);
      expect(doc.data()!['role'], 'mechanic');
      expect(doc.data()!['specialities'], ['phone', 'laptop']);
      expect(doc.data()!['displayName'], 'M');
    });

    test('omits specialities for customer', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u2', email: 'c@b.com'),
      );
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      const req = SignupRequest(
        email: 'c@b.com',
        password: 'pass1234',
        displayName: 'C',
        avatarId: 'food',
        city: 'BKK',
        bio: '',
        role: UserRole.customer,
      );
      final res = await repo.writeUserProfile('u2', req);
      expect(res.isRight(), true);
      final doc = await db.collection('users').doc('u2').get();
      expect(doc.data()!.containsKey('specialities'), false);
      expect(doc.data()!['role'], 'customer');
    });
  });

  group('authStateChanges', () {
    test('emits null when not signed in', () async {
      final auth = MockFirebaseAuth();
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      final first = await repo.authStateChanges().first;
      expect(first, isNull);
    });

    test('emits AppUser when signed in and user doc present', () async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'a@b.com'),
      );
      await db.collection('users').doc('u1').set({
        'email': 'a@b.com',
        'role': 'mechanic',
        'displayName': 'M',
        'avatarId': 'cat',
        'city': 'BKK',
        'bio': '',
      });
      final repo = AuthRepositoryImpl(auth: auth, firestore: db);
      final first = await repo.authStateChanges().first;
      expect(first, isNotNull);
      expect(first!.uid, 'u1');
      expect(first.role, UserRole.mechanic);
    });
  });
}
