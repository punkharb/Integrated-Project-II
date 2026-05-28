import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/ratings/domain/rating.dart';

void main() {
  group('Rating', () {
    test('stores every field; tags defaults empty', () {
      final r = Rating(
        id: 'r1',
        jobId: 'j1',
        fromUid: 'a',
        toUid: 'b',
        stars: 5,
        comment: 'great',
        createdAt: DateTime(2026),
      );
      expect(r.id, 'r1');
      expect(r.jobId, 'j1');
      expect(r.fromUid, 'a');
      expect(r.toUid, 'b');
      expect(r.stars, 5);
      expect(r.comment, 'great');
      expect(r.tags, isEmpty);
    });

    test('tags list is preserved', () {
      final r = Rating(
        id: 'r1',
        jobId: 'j1',
        fromUid: 'a',
        toUid: 'b',
        stars: 5,
        comment: '',
        createdAt: DateTime(2026),
        tags: const ['on_time', 'friendly'],
      );
      expect(r.tags, ['on_time', 'friendly']);
    });
  });

  group('kRatingTags + ratingTagLabel', () {
    test('catalog has unique ids and non-empty labels', () {
      final ids = <String>{};
      for (final t in kRatingTags) {
        expect(t['id'], isNotNull);
        expect(t['label'], isNotEmpty);
        expect(ids.add(t['id']!), true);
      }
    });

    test('ratingTagLabel returns canonical label for known id', () {
      expect(ratingTagLabel('on_time'), 'On time');
      expect(ratingTagLabel('clear_pricing'), 'Clear pricing');
    });

    test('ratingTagLabel falls back to the id when unknown', () {
      expect(ratingTagLabel('alien_tag'), 'alien_tag');
    });
  });
}
