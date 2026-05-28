import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/chat/domain/chat.dart';
import 'package:repairapp/features/chat/domain/message.dart';

void main() {
  group('Chat', () {
    test('stores all required fields', () {
      final c = Chat(
        id: 'c1',
        participants: const ['a', 'b'],
        lastMessage: 'hi',
        lastMessageAt: DateTime(2026, 5, 1),
        postId: 'p1',
      );
      expect(c.id, 'c1');
      expect(c.participants, ['a', 'b']);
      expect(c.lastMessage, 'hi');
      expect(c.lastMessageAt, DateTime(2026, 5, 1));
      expect(c.postId, 'p1');
    });

    test('postId defaults to null when omitted', () {
      final c = Chat(
        id: 'c1',
        participants: const [],
        lastMessage: '',
        lastMessageAt: DateTime(2026),
      );
      expect(c.postId, isNull);
    });
  });

  group('Message', () {
    test('readBy defaults empty, deleted/isSystem default false', () {
      final m = Message(
        id: 'm',
        senderUid: 'u',
        text: 'hi',
        sentAt: DateTime(2026, 5, 1),
      );
      expect(m.readBy, isEmpty);
      expect(m.deleted, false);
      expect(m.isSystem, false);
      expect(m.imageUrl, isNull);
      expect(m.replyToMessageId, isNull);
      expect(m.replyToPreview, isNull);
      expect(m.editedAt, isNull);
    });

    test('stores every field when provided', () {
      final m = Message(
        id: 'm1',
        senderUid: 'u1',
        text: 'hello',
        sentAt: DateTime(2026, 5, 1),
        imageUrl: 'https://img',
        readBy: const ['u2'],
        replyToMessageId: 'm0',
        replyToPreview: 'old',
        deleted: true,
        editedAt: DateTime(2026, 5, 2),
        isSystem: true,
      );
      expect(m.imageUrl, 'https://img');
      expect(m.readBy, ['u2']);
      expect(m.replyToMessageId, 'm0');
      expect(m.replyToPreview, 'old');
      expect(m.deleted, true);
      expect(m.editedAt, DateTime(2026, 5, 2));
      expect(m.isSystem, true);
    });
  });
}
