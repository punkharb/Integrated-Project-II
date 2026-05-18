import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'chat.dart';
import 'message.dart';

abstract class ChatRepository {
  Stream<List<Chat>> watchChats(String uid);
  Stream<Chat?> watchChat(String chatId);
  Stream<List<Message>> watchMessages(String chatId);
  Future<Either<Failure, Unit>> sendMessage({
    required String chatId,
    required String senderUid,
    required String text,
    String? imageUrl,
    String? replyToMessageId,
    String? replyToPreview,
    bool isSystem,
  });
  Future<Either<Failure, Chat>> openOrCreate({
    required String postId,
    required String customerUid,
    required String mechanicUid,
  });
  Future<Either<Failure, Unit>> clearMessages(String chatId);
  Future<Either<Failure, Unit>> deleteChat(String chatId);
  Future<Either<Failure, Unit>> editMessage({
    required String chatId,
    required String messageId,
    required String newText,
  });
  Future<Either<Failure, Unit>> deleteMessage({
    required String chatId,
    required String messageId,
  });
  Future<void> markMessagesRead({
    required String chatId,
    required String uid,
    required List<String> messageIds,
  });
}
