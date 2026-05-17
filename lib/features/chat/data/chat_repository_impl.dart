import 'package:dartz/dartz.dart';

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
  Stream<List<Message>> watchMessages(String chatId) =>
      _ds.watchMessages(chatId);

  @override
  Future<Either<Failure, Unit>> sendMessage({
    required String chatId,
    required String senderUid,
    required String text,
  }) async {
    try {
      await _ds.sendMessage(
        chatId: chatId,
        senderUid: senderUid,
        text: text.trim(),
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(e.toString()));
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
      return Left(Failure(e.toString()));
    }
  }
}
