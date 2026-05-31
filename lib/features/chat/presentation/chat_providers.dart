import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/chat_repository_impl.dart';
import '../domain/chat.dart';
import '../domain/chat_repository.dart';
import '../domain/message.dart';

part 'chat_providers.g.dart';

@Riverpod(keepAlive: true)
ChatRepository chatRepository(ChatRepositoryRef ref) => ChatRepositoryImpl();

@riverpod
Stream<List<Chat>> chats(ChatsRef ref, String uid) =>
    ref.watch(chatRepositoryProvider).watchChats(uid);

@riverpod
Stream<Chat?> chatById(ChatByIdRef ref, String chatId) =>
    ref.watch(chatRepositoryProvider).watchChat(chatId);

@riverpod
Stream<List<Message>> messages(MessagesRef ref, String chatId) =>
    ref.watch(chatRepositoryProvider).watchMessages(chatId);

/// Count of messages not yet read by [uid] for the given chat. Used by the
/// chats list to render the orange unread badge.
@riverpod
int unreadCount(UnreadCountRef ref, ({String chatId, String uid}) key) {
  final msgs =
      ref.watch(messagesProvider(key.chatId)).asData?.value ?? const [];
  return msgs.where((m) {
    if (m.senderUid == key.uid) return false;
    if (m.deleted) return false;
    return !m.readBy.contains(key.uid);
  }).length;
}

/// In-memory mute set keyed by chatId. MVP-only: not persisted across
/// sessions. If we ship persistence later, back this with a Hive service
/// rather than a raw box write.
// ignore: avoid_final_parameters
final mutedChatsProvider = StateProvider<Set<String>>((_) => <String>{});

/// In-memory blocked-users set keyed by uid. MVP-only: not persisted across
/// sessions.
// ignore: avoid_final_parameters
final blockedUsersProvider = StateProvider<Set<String>>((_) => <String>{});

/// Per-chat search query. Empty string means the search bar is closed /
/// inactive — the chat list shows everything. `autoDispose.family` so each
/// chat screen gets its own scoped state that's cleaned up on pop.
final chatSearchQueryProvider = StateProvider.autoDispose
    .family<String, String>((ref, id) => '');
