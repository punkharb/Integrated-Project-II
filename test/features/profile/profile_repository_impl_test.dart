// ProfileRepositoryImpl unit tests.
//
// Stubs ProfileFirestoreDatasource with mocktail and checks both watcher
// passthrough and the Either<Failure, T> mapping on updateProfile and
// all three portfolio methods.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/core/services/supabase_photo_upload.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/profile/data/profile_firestore_datasource.dart';
import 'package:repairapp/features/profile/data/profile_repository_impl.dart';
import 'package:repairapp/features/profile/domain/portfolio_item.dart';
import 'package:repairapp/features/profile/domain/profile.dart';

class _MockDs extends Mock implements ProfileFirestoreDatasource {}

class _MockUploader extends Mock implements SupabasePhotoUpload {}

void main() {
  late _MockDs ds;
  late _MockUploader uploader;
  late ProfileRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    ds = _MockDs();
    uploader = _MockUploader();
    repo = ProfileRepositoryImpl(ds: ds, uploader: uploader);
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

  group('watchPortfolio', () {
    test('forwards uid to datasource', () {
      final item = PortfolioItem(
        id: 'p1',
        photoUrl: 'https://example.com/1.jpg',
        createdAt: DateTime(2025),
      );
      when(
        () => ds.watchPortfolio('u1'),
      ).thenAnswer((_) => Stream.value([item]));
      repo.watchPortfolio('u1');
      verify(() => ds.watchPortfolio('u1')).called(1);
    });
  });

  group('addPortfolioItem', () {
    final bytes = Uint8List.fromList([1, 2, 3]);

    test('right on success — uploads then stores url', () async {
      when(
        () => uploader.uploadPortfolioPhoto(
          uid: 'u1',
          filename: any(named: 'filename'),
          bytes: bytes,
        ),
      ).thenAnswer((_) async => 'https://cdn.example.com/photo.jpg');
      when(
        () => ds.addPortfolioItem(
          uid: 'u1',
          photoUrl: 'https://cdn.example.com/photo.jpg',
        ),
      ).thenAnswer((_) async => 'newDocId');

      final res = await repo.addPortfolioItem(uid: 'u1', bytes: bytes);

      expect(res.isRight(), true);
      verify(
        () => uploader.uploadPortfolioPhoto(
          uid: 'u1',
          filename: any(named: 'filename'),
          bytes: bytes,
        ),
      ).called(1);
      verify(
        () => ds.addPortfolioItem(
          uid: 'u1',
          photoUrl: 'https://cdn.example.com/photo.jpg',
        ),
      ).called(1);
    });

    test('left when upload throws', () async {
      when(
        () => uploader.uploadPortfolioPhoto(
          uid: any(named: 'uid'),
          filename: any(named: 'filename'),
          bytes: any(named: 'bytes'),
        ),
      ).thenThrow(Exception('storage error'));

      final res = await repo.addPortfolioItem(uid: 'u1', bytes: bytes);

      expect(res.isLeft(), true);
      verifyNever(
        () => ds.addPortfolioItem(
          uid: any(named: 'uid'),
          photoUrl: any(named: 'photoUrl'),
        ),
      );
    });

    test('left when datasource throws after successful upload', () async {
      when(
        () => uploader.uploadPortfolioPhoto(
          uid: any(named: 'uid'),
          filename: any(named: 'filename'),
          bytes: any(named: 'bytes'),
        ),
      ).thenAnswer((_) async => 'https://cdn.example.com/photo.jpg');
      when(
        () => ds.addPortfolioItem(
          uid: any(named: 'uid'),
          photoUrl: any(named: 'photoUrl'),
        ),
      ).thenThrow(Exception('firestore error'));

      final res = await repo.addPortfolioItem(uid: 'u1', bytes: bytes);

      expect(res.isLeft(), true);
    });
  });

  group('deletePortfolioItem', () {
    test('right on success — forwards uid and itemId', () async {
      when(
        () => ds.deletePortfolioItem(uid: 'u1', itemId: 'p1'),
      ).thenAnswer((_) async {});

      final res = await repo.deletePortfolioItem(uid: 'u1', itemId: 'p1');

      expect(res.isRight(), true);
      verify(() => ds.deletePortfolioItem(uid: 'u1', itemId: 'p1')).called(1);
    });

    test('left on failure', () async {
      when(
        () => ds.deletePortfolioItem(
          uid: any(named: 'uid'),
          itemId: any(named: 'itemId'),
        ),
      ).thenThrow(Exception('delete failed'));

      final res = await repo.deletePortfolioItem(uid: 'u1', itemId: 'p1');

      expect(res.isLeft(), true);
    });
  });
}
