// PostRepositoryImpl unit tests.
//
// Wires a mocktail-stubbed PostFirestoreDatasource + MockFirebaseAuth so the
// repository's Either<Failure, T> mapping can be exercised without touching
// real Firebase. Covers every public method's happy path and the failure
// branch.

import 'package:dartz/dartz.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/features/posts/data/post_firestore_datasource.dart';
import 'package:repairapp/features/posts/data/post_repository_impl.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/post_repository.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';

class _MockDs extends Mock implements PostFirestoreDatasource {}

Post _post(String id) => Post(
  id: id,
  ownerUid: 'u1',
  title: 't',
  description: 'd',
  category: PostCategory.repair,
  tagId: 'phone',
  photos: const [],
  priceMin: 0,
  priceMax: 0,
  city: 'BKK',
  status: PostStatus.open,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late _MockDs ds;
  late MockFirebaseAuth auth;
  late PostRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(
      const NewPostDraft(
        title: '',
        description: '',
        category: PostCategory.repair,
        tagId: '',
        photos: [],
        priceMin: 0,
        priceMax: 0,
        city: '',
      ),
    );
    registerFallbackValue(PostStatus.open);
    registerFallbackValue(const FeedFilter());
  });

  setUp(() {
    ds = _MockDs();
    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'a@b.com'),
    );
    repo = PostRepositoryImpl(ds: ds, auth: auth);
  });

  group('watch streams pass through datasource', () {
    test('watchFeed forwards filter', () {
      final stream = Stream.value(<Post>[_post('p1')]);
      when(() => ds.watchFeed(any())).thenAnswer((_) => stream);
      final result = repo.watchFeed(const FeedFilter());
      expect(result, isA<Stream<List<Post>>>());
      verify(() => ds.watchFeed(any())).called(1);
    });

    test('watchMyPosts forwards uid', () {
      when(
        () => ds.watchMyPosts('u1'),
      ).thenAnswer((_) => Stream.value(<Post>[_post('p1')]));
      repo.watchMyPosts('u1');
      verify(() => ds.watchMyPosts('u1')).called(1);
    });

    test('watchPost forwards id', () {
      when(
        () => ds.watchPost('p1'),
      ).thenAnswer((_) => Stream.value(_post('p1')));
      repo.watchPost('p1');
      verify(() => ds.watchPost('p1')).called(1);
    });
  });

  group('createPost', () {
    test('right on success', () async {
      when(
        () => ds.create(
          ownerUid: 'u1',
          draft: any(named: 'draft'),
        ),
      ).thenAnswer((_) async => _post('new'));
      final res = await repo.createPost(
        const NewPostDraft(
          title: 't',
          description: 'd',
          category: PostCategory.repair,
          tagId: 'phone',
          photos: [],
          priceMin: 0,
          priceMax: 0,
          city: 'BKK',
        ),
      );
      expect(res.isRight(), true);
      expect(res.getOrElse(() => _post('x')).id, 'new');
    });

    test('left "Not authenticated" when no user', () async {
      final unauth = MockFirebaseAuth();
      final r = PostRepositoryImpl(ds: ds, auth: unauth);
      final res = await r.createPost(
        const NewPostDraft(
          title: '',
          description: '',
          category: PostCategory.repair,
          tagId: '',
          photos: [],
          priceMin: 0,
          priceMax: 0,
          city: '',
        ),
      );
      expect(res.isLeft(), true);
      res.fold((f) => expect(f.message, 'Not authenticated'), (_) {});
      verifyNever(
        () => ds.create(
          ownerUid: any(named: 'ownerUid'),
          draft: any(named: 'draft'),
        ),
      );
    });

    test('left on datasource throw', () async {
      when(
        () => ds.create(
          ownerUid: any(named: 'ownerUid'),
          draft: any(named: 'draft'),
        ),
      ).thenThrow(Exception('boom'));
      final res = await repo.createPost(
        const NewPostDraft(
          title: '',
          description: '',
          category: PostCategory.repair,
          tagId: '',
          photos: [],
          priceMin: 0,
          priceMax: 0,
          city: '',
        ),
      );
      expect(res.isLeft(), true);
    });
  });

  group('updateStatus', () {
    test('right on success', () async {
      when(
        () => ds.updateStatus('p1', PostStatus.matched),
      ).thenAnswer((_) async {});
      final res = await repo.updateStatus('p1', PostStatus.matched);
      expect(res, const Right<dynamic, Unit>(unit));
    });

    test('left on failure', () async {
      when(() => ds.updateStatus(any(), any())).thenThrow(Exception('x'));
      final res = await repo.updateStatus('p1', PostStatus.matched);
      expect(res.isLeft(), true);
    });
  });

  group('acceptAndCreateJob', () {
    test('right on success', () async {
      when(
        () => ds.acceptAndCreateJob(
          postId: any(named: 'postId'),
          mechanicUid: any(named: 'mechanicUid'),
          customerUid: any(named: 'customerUid'),
          title: any(named: 'title'),
          agreedPrice: any(named: 'agreedPrice'),
        ),
      ).thenAnswer((_) async {});
      final res = await repo.acceptAndCreateJob(
        postId: 'p1',
        mechanicUid: 'mech',
        customerUid: 'cust',
        title: 'Fix phone',
        agreedPrice: 100,
      );
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(
        () => ds.acceptAndCreateJob(
          postId: any(named: 'postId'),
          mechanicUid: any(named: 'mechanicUid'),
          customerUid: any(named: 'customerUid'),
          title: any(named: 'title'),
          agreedPrice: any(named: 'agreedPrice'),
        ),
      ).thenThrow(Exception('x'));
      final res = await repo.acceptAndCreateJob(
        postId: 'p1',
        mechanicUid: 'mech',
        customerUid: 'cust',
        title: 'Fix phone',
        agreedPrice: 100,
      );
      expect(res.isLeft(), true);
    });
  });

  group('attachPhotos', () {
    test('right on success', () async {
      when(() => ds.attachPhotos('p1', const ['a'])).thenAnswer((_) async {});
      final res = await repo.attachPhotos('p1', const ['a']);
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(() => ds.attachPhotos(any(), any())).thenThrow(Exception('x'));
      final res = await repo.attachPhotos('p1', const []);
      expect(res.isLeft(), true);
    });
  });

  group('updatePost', () {
    test('right on success', () async {
      when(() => ds.update('p1', any())).thenAnswer((_) async {});
      final res = await repo.updatePost(
        'p1',
        const NewPostDraft(
          title: 't',
          description: 'd',
          category: PostCategory.repair,
          tagId: 'phone',
          photos: [],
          priceMin: 0,
          priceMax: 0,
          city: '',
        ),
      );
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(() => ds.update(any(), any())).thenThrow(Exception('x'));
      final res = await repo.updatePost(
        'p1',
        const NewPostDraft(
          title: '',
          description: '',
          category: PostCategory.repair,
          tagId: '',
          photos: [],
          priceMin: 0,
          priceMax: 0,
          city: '',
        ),
      );
      expect(res.isLeft(), true);
    });
  });
}
