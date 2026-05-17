import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'chat.dart';
import 'message.dart';

abstract class ChatRepository {
  Stream<List<Chat>> watchChats(String uid);
  Stream<List<Message>> watchMessages(String chatId);
  Future<Either<Failure, Unit>> sendMessage({
    required String chatId,
    required String senderUid,
    required String text,
  });
  Future<Either<Failure, Chat>> openOrCreate({
    required String postId,
    required String customerUid,
    required String mechanicUid,
  });
}
