import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';

void main() {
  group('PostStatus', () {
    test('id round-trip', () {
      for (final s in PostStatus.values) {
        expect(PostStatus.fromId(s.id), s);
      }
    });

    test('in_progress wire id maps to inProgress enum', () {
      expect(PostStatus.fromId('in_progress'), PostStatus.inProgress);
      expect(PostStatus.inProgress.id, 'in_progress');
    });

    test('default open on unknown', () {
      expect(PostStatus.fromId('foo'), PostStatus.open);
    });
  });
}
