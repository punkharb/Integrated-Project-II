// ChatRepositoryImpl unit tests.
//
// Mocks ChatFirestoreDatasource and asserts Either<Failure, T> mapping +
// markMessagesRead's best-effort swallow-error semantics.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/features/chat/data/chat_firestore_datasource.dart';
import 'package:repairapp/features/chat/data/chat_repository_impl.dart';
import 'package:repairapp/features/chat/domain/chat.dart';
import 'package:repairapp/features/chat/domain/message.dart';

class _MockDs extends Mock implements ChatFirestoreDatasource {}

void main() {
  late _MockDs ds;
  late ChatRepositoryImpl repo;

  setUp(() {
    ds = _MockDs();
    repo = ChatRepositoryImpl(ds: ds);
  });

  group('watchers pass through', () {
    test('watchChats forwards uid', () {
      when(() => ds.watchChats('u1'))
          .thenAnswer((_) => Stream.value(const <Chat>[]));
      repo.watchChats('u1');
      verify(() => ds.watchChats('u1')).called(1);
    });

    test('watchChat forwards id', () {
      when(() => ds.watchChat('c1')).thenAnswer((_) => Stream.value(null));
      repo.watchChat('c1');
      verify(() => ds.watchChat('c1')).called(1);
    });

    test('watchMessages forwards chat id', () {
      when(() => ds.watchMessages('c1'))
          .thenAnswer((_) => Stream.value(const <Message>[]));
      repo.watchMessages('c1');
      verify(() => ds.watchMessages('c1')).called(1);
    });
  });

  group('sendMessage', () {
    test('right; trims text before forwarding', () async {
      when(() => ds.sendMessage(
            chatId: 'c1',
            senderUid: 'u1',
            text: 'hi',
            imageUrl: null,
            replyToMessageId: null,
            replyToPreview: null,
            isSystem: false,
          )).thenAnswer((_) async {});
      final res = await repo.sendMessage(
        chatId: 'c1',
        senderUid: 'u1',
        text: '  hi  ',
      );
      expect(res.isRight(), true);
      verify(() => ds.sendMessage(
            chatId: 'c1',
            senderUid: 'u1',
            text: 'hi',
            imageUrl: null,
            replyToMessageId: null,
            replyToPreview: null,
            isSystem: false,
          )).called(1);
    });

    test('left on failure', () async {
      when(() => ds.sendMessage(
            chatId: any(named: 'chatId'),
            senderUid: any(named: 'senderUid'),
            text: any(named: 'text'),
            imageUrl: any(named: 'imageUrl'),
            replyToMessageId: any(named: 'replyToMessageId'),
            replyToPreview: any(named: 'replyToPreview'),
            isSystem: any(named: 'isSystem'),
          )).thenThrow(Exception('boom'));
      final res = await repo.sendMessage(
        chatId: 'c1',
        senderUid: 'u1',
        text: 'hi',
      );
      expect(res.isLeft(), true);
    });
  });

  group('clearMessages', () {
    test('right on success', () async {
      when(() => ds.clearMessages('c1')).thenAnswer((_) async {});
      final res = await repo.clearMessages('c1');
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(() => ds.clearMessages(any())).thenThrow(Exception('x'));
      final res = await repo.clearMessages('c1');
      expect(res.isLeft(), true);
    });
  });

  group('deleteChat', () {
    test('right on success', () async {
      when(() => ds.deleteChat('c1')).thenAnswer((_) async {});
      final res = await repo.deleteChat('c1');
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(() => ds.deleteChat(any())).thenThrow(Exception('x'));
      final res = await repo.deleteChat('c1');
      expect(res.isLeft(), true);
    });
  });

  group('editMessage', () {
    test('right, trims text', () async {
      when(() => ds.editMessage(
            chatId: 'c1',
            messageId: 'm1',
            newText: 'updated',
          )).thenAnswer((_) async {});
      final res = await repo.editMessage(
        chatId: 'c1',
        messageId: 'm1',
        newText: '  updated  ',
      );
      expect(res.isRight(), true);
      verify(() => ds.editMessage(
            chatId: 'c1',
            messageId: 'm1',
            newText: 'updated',
          )).called(1);
    });

    test('left on failure', () async {
      when(() => ds.editMessage(
            chatId: any(named: 'chatId'),
            messageId: any(named: 'messageId'),
            newText: any(named: 'newText'),
          )).thenThrow(Exception('x'));
      final res = await repo.editMessage(
        chatId: 'c1',
        messageId: 'm1',
        newText: 'x',
      );
      expect(res.isLeft(), true);
    });
  });

  group('deleteMessage', () {
    test('right on success', () async {
      when(() => ds.deleteMessage(chatId: 'c1', messageId: 'm1'))
          .thenAnswer((_) async {});
      final res = await repo.deleteMessage(chatId: 'c1', messageId: 'm1');
      expect(res.isRight(), true);
    });

    test('left on failure', () async {
      when(() => ds.deleteMessage(
              chatId: any(named: 'chatId'),
              messageId: any(named: 'messageId')))
          .thenThrow(Exception('x'));
      final res = await repo.deleteMessage(chatId: 'c1', messageId: 'm1');
      expect(res.isLeft(), true);
    });
  });

  group('markMessagesRead (best effort)', () {
    test('forwards args', () async {
      when(() => ds.markMessagesRead(
            chatId: 'c1',
            uid: 'u1',
            messageIds: const ['m1', 'm2'],
          )).thenAnswer((_) async {});
      await repo.markMessagesRead(
        chatId: 'c1',
        uid: 'u1',
        messageIds: const ['m1', 'm2'],
      );
      verify(() => ds.markMessagesRead(
            chatId: 'c1',
            uid: 'u1',
            messageIds: const ['m1', 'm2'],
          )).called(1);
    });

    test('swallows errors (does not throw)', () async {
      when(() => ds.markMessagesRead(
              chatId: any(named: 'chatId'),
              uid: any(named: 'uid'),
              messageIds: any(named: 'messageIds')))
          .thenThrow(Exception('boom'));
      // Should NOT throw.
      await repo.markMessagesRead(
        chatId: 'c1',
        uid: 'u1',
        messageIds: const ['m1'],
      );
    });
  });

  group('openOrCreate', () {
    test('right on success', () async {
      final chat = Chat(
        id: 'c1',
        participants: const ['u1', 'u2'],
        lastMessage: '',
        lastMessageAt: DateTime(2026),
      );
      when(() => ds.openOrCreate(
            postId: 'p1',
            customerUid: 'u1',
            mechanicUid: 'u2',
          )).thenAnswer((_) async => chat);
      final res = await repo.openOrCreate(
        postId: 'p1',
        customerUid: 'u1',
        mechanicUid: 'u2',
      );
      expect(res.isRight(), true);
      res.fold((_) => fail('expected right'), (c) => expect(c.id, 'c1'));
    });

    test('left on failure', () async {
      when(() => ds.openOrCreate(
              postId: any(named: 'postId'),
              customerUid: any(named: 'customerUid'),
              mechanicUid: any(named: 'mechanicUid')))
          .thenThrow(Exception('x'));
      final res = await repo.openOrCreate(
        postId: 'p1',
        customerUid: 'a',
        mechanicUid: 'b',
      );
      expect(res.isLeft(), true);
    });
  });
}
