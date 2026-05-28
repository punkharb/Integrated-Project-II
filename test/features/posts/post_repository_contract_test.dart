import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/posts/domain/post_repository.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';

void main() {
  group('FeedFilter', () {
    test('default constructor leaves category + city null, status = open', () {
      const f = FeedFilter();
      expect(f.category, isNull);
      expect(f.city, isNull);
      expect(f.status, PostStatus.open);
    });

    test('stores explicit values', () {
      const f = FeedFilter(
        category: PostCategory.sell,
        city: 'BKK',
        status: PostStatus.matched,
      );
      expect(f.category, PostCategory.sell);
      expect(f.city, 'BKK');
      expect(f.status, PostStatus.matched);
    });

    test('status can be explicitly null', () {
      const f = FeedFilter(status: null);
      expect(f.status, isNull);
    });
  });

  group('NewPostDraft', () {
    test('stores every required field', () {
      const d = NewPostDraft(
        title: 'T',
        description: 'D',
        category: PostCategory.repair,
        tagId: 'phone',
        photos: ['a', 'b'],
        priceMin: 50,
        priceMax: 100,
        city: 'BKK',
      );
      expect(d.title, 'T');
      expect(d.description, 'D');
      expect(d.category, PostCategory.repair);
      expect(d.tagId, 'phone');
      expect(d.photos, ['a', 'b']);
      expect(d.priceMin, 50);
      expect(d.priceMax, 100);
      expect(d.city, 'BKK');
    });
  });
}
