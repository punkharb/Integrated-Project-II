import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/chat_repository_impl.dart';
import '../domain/chat.dart';
import '../domain/chat_repository.dart';
import '../domain/message.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (_) => ChatRepositoryImpl(),
);

final chatsProvider = StreamProvider.autoDispose.family<List<Chat>, String>((
  ref,
  uid,
) {
  return ref.watch(chatRepositoryProvider).watchChats(uid);
});

final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>((ref, chatId) {
      return ref.watch(chatRepositoryProvider).watchMessages(chatId);
    });
