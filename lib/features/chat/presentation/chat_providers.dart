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

final chatByIdProvider = StreamProvider.autoDispose.family<Chat?, String>((
  ref,
  chatId,
) {
  return ref.watch(chatRepositoryProvider).watchChat(chatId);
});

final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>((ref, chatId) {
      return ref.watch(chatRepositoryProvider).watchMessages(chatId);
    });

/// Count of messages not yet read by [uid] for the given chat. Used by the
/// chats list to render the orange unread badge (Figma 35:2423).
final unreadCountProvider = Provider.autoDispose
    .family<int, ({String chatId, String uid})>((ref, key) {
      final msgs =
          ref.watch(messagesProvider(key.chatId)).asData?.value ?? const [];
      return msgs.where((m) {
        if (m.senderUid == key.uid) return false;
        if (m.deleted) return false;
        return !m.readBy.contains(key.uid);
      }).length;
    });

/// In-memory mute set keyed by chatId. MVP-only: not persisted across
/// sessions. If we ship persistence later, back this with a Hive service
/// rather than a raw box write.
final mutedChatsProvider = StateProvider<Set<String>>((_) => <String>{});

/// In-memory blocked-users set keyed by uid. MVP-only: not persisted across
/// sessions.
final blockedUsersProvider = StateProvider<Set<String>>((_) => <String>{});

/// Per-chat search query. Empty string means the search bar is closed /
/// inactive — the chat list shows everything. `autoDispose.family` so each
/// chat screen gets its own scoped state that's cleaned up on pop.
final chatSearchQueryProvider = StateProvider.autoDispose
    .family<String, String>((_, _) => '');
