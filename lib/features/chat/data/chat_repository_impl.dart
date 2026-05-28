import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/chat.dart';
import '../domain/chat_repository.dart';
import '../domain/message.dart';
import 'chat_firestore_datasource.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl({ChatFirestoreDatasource? ds})
    : _ds = ds ?? ChatFirestoreDatasource();

  final ChatFirestoreDatasource _ds;

  @override
  Stream<List<Chat>> watchChats(String uid) => _ds.watchChats(uid);

  @override
  Stream<Chat?> watchChat(String chatId) => _ds.watchChat(chatId);

  @override
  Stream<List<Message>> watchMessages(String chatId) =>
      _ds.watchMessages(chatId);

  @override
  Future<Either<Failure, Unit>> sendMessage({
    required String chatId,
    required String senderUid,
    required String text,
    String? imageUrl,
    String? replyToMessageId,
    String? replyToPreview,
    bool isSystem = false,
  }) async {
    try {
      await _ds.sendMessage(
        chatId: chatId,
        senderUid: senderUid,
        text: text.trim(),
        imageUrl: imageUrl,
        replyToMessageId: replyToMessageId,
        replyToPreview: replyToPreview,
        isSystem: isSystem,
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> clearMessages(String chatId) async {
    try {
      await _ds.clearMessages(chatId);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteChat(String chatId) async {
    try {
      await _ds.deleteChat(chatId);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> editMessage({
    required String chatId,
    required String messageId,
    required String newText,
  }) async {
    try {
      await _ds.editMessage(
        chatId: chatId,
        messageId: messageId,
        newText: newText.trim(),
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    try {
      await _ds.deleteMessage(chatId: chatId, messageId: messageId);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<void> markMessagesRead({
    required String chatId,
    required String uid,
    required List<String> messageIds,
  }) async {
    try {
      await _ds.markMessagesRead(
        chatId: chatId,
        uid: uid,
        messageIds: messageIds,
      );
    } catch (_) {
      // Best-effort. Permission-denied races + index lag are non-fatal.
    }
  }

  @override
  Future<Either<Failure, Chat>> openOrCreate({
    required String postId,
    required String customerUid,
    required String mechanicUid,
  }) async {
    try {
      final chat = await _ds.openOrCreate(
        postId: postId,
        customerUid: customerUid,
        mechanicUid: mechanicUid,
      );
      return Right(chat);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
