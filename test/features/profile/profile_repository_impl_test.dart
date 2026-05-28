// ProfileRepositoryImpl unit tests.
//
// Stubs ProfileFirestoreDatasource with mocktail and checks both watcher
// passthrough and the Either<Failure, T> mapping on updateProfile.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/profile/data/profile_firestore_datasource.dart';
import 'package:repairapp/features/profile/data/profile_repository_impl.dart';
import 'package:repairapp/features/profile/domain/profile.dart';

class _MockDs extends Mock implements ProfileFirestoreDatasource {}

void main() {
  late _MockDs ds;
  late ProfileRepositoryImpl repo;

  setUp(() {
    ds = _MockDs();
    repo = ProfileRepositoryImpl(ds: ds);
  });

  test('watchProfile forwards uid', () {
    when(() => ds.watchProfile('u1')).thenAnswer(
      (_) => Stream.value(
        const Profile(
          uid: 'u1',
          displayName: 'A',
          email: 'a@b.com',
          avatarId: 'food',
          city: '',
          bio: '',
          role: UserRole.customer,
        ),
      ),
    );
    repo.watchProfile('u1');
    verify(() => ds.watchProfile('u1')).called(1);
  });

  group('updateProfile', () {
    test('right on success', () async {
      when(
        () => ds.update(
          uid: 'u1',
          displayName: 'A',
          avatarId: null,
          city: null,
          bio: null,
          specialities: null,
        ),
      ).thenAnswer((_) async {});
      final res = await repo.updateProfile(uid: 'u1', displayName: 'A');
      expect(res.isRight(), true);
    });

    test('forwards every optional field', () async {
      when(
        () => ds.update(
          uid: 'u1',
          displayName: 'A',
          avatarId: 'cat',
          city: 'BKK',
          bio: 'pro',
          specialities: ['phone'],
        ),
      ).thenAnswer((_) async {});
      final res = await repo.updateProfile(
        uid: 'u1',
        displayName: 'A',
        avatarId: 'cat',
        city: 'BKK',
        bio: 'pro',
        specialities: const ['phone'],
      );
      expect(res.isRight(), true);
      verify(
        () => ds.update(
          uid: 'u1',
          displayName: 'A',
          avatarId: 'cat',
          city: 'BKK',
          bio: 'pro',
          specialities: ['phone'],
        ),
      ).called(1);
    });

    test('left on failure', () async {
      when(
        () => ds.update(
          uid: any(named: 'uid'),
          displayName: any(named: 'displayName'),
          avatarId: any(named: 'avatarId'),
          city: any(named: 'city'),
          bio: any(named: 'bio'),
          specialities: any(named: 'specialities'),
        ),
      ).thenThrow(Exception('boom'));
      final res = await repo.updateProfile(uid: 'u1');
      expect(res.isLeft(), true);
    });
  });
}
