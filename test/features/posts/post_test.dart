import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';

Post _make({
  String id = 'p1',
  String title = 'Phone repair',
  PostStatus status = PostStatus.open,
  PostCategory category = PostCategory.repair,
}) => Post(
  id: id,
  ownerUid: 'u1',
  title: title,
  description: 'Cracked screen',
  category: category,
  tagId: 'phone',
  photos: const ['https://x/p.jpg'],
  priceMin: 100,
  priceMax: 200,
  city: 'BKK',
  status: status,
  createdAt: DateTime(2026, 5, 1),
  updatedAt: DateTime(2026, 5, 1),
);

void main() {
  group('Post', () {
    test('copyWith preserves id, ownerUid, createdAt', () {
      final base = _make();
      final next = base.copyWith(title: 'New title');
      expect(next.id, base.id);
      expect(next.ownerUid, base.ownerUid);
      expect(next.createdAt, base.createdAt);
      expect(next.title, 'New title');
    });

    test('copyWith updates every covered field', () {
      final base = _make();
      final next = base.copyWith(
        title: 'T',
        description: 'D',
        category: PostCategory.sell,
        photos: const ['a'],
        priceMin: 1,
        priceMax: 2,
        city: 'X',
        status: PostStatus.matched,
        matchedMechanicUid: 'mech',
        updatedAt: DateTime(2026, 6, 1),
      );
      expect(next.title, 'T');
      expect(next.description, 'D');
      expect(next.category, PostCategory.sell);
      expect(next.photos, ['a']);
      expect(next.priceMin, 1);
      expect(next.priceMax, 2);
      expect(next.city, 'X');
      expect(next.status, PostStatus.matched);
      expect(next.matchedMechanicUid, 'mech');
      expect(next.updatedAt, DateTime(2026, 6, 1));
    });

    test('copyWith with no args is a value-equal clone', () {
      final base = _make();
      final next = base.copyWith();
      expect(next.id, base.id);
      expect(next.title, base.title);
      expect(next.status, base.status);
      expect(next.priceMin, base.priceMin);
    });

    test('default tagId is empty when omitted', () {
      final p = Post(
        id: 'p',
        ownerUid: 'u',
        title: 't',
        description: 'd',
        category: PostCategory.repair,
        photos: const [],
        priceMin: 0,
        priceMax: 0,
        city: '',
        status: PostStatus.open,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      expect(p.tagId, '');
      expect(p.matchedMechanicUid, isNull);
    });
  });

  group('PostStatus.label', () {
    test('every status produces a non-empty label', () {
      for (final s in PostStatus.values) {
        expect(s.label, isNotEmpty);
      }
    });

    test('inProgress label is friendly', () {
      expect(PostStatus.inProgress.label, 'In progress');
    });
  });

  group('PostCategory', () {
    test('round-trips via id', () {
      for (final c in PostCategory.values) {
        expect(PostCategory.fromId(c.id), c);
      }
    });

    test('defaults to repair on unknown / null', () {
      expect(PostCategory.fromId(null), PostCategory.repair);
      expect(PostCategory.fromId('alien'), PostCategory.repair);
    });
  });
}
