import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/chat.dart';
import '../domain/message.dart';

class ChatFirestoreDatasource {
  ChatFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('chats');

  /// Deterministic chat doc id for a customer-mechanic pair. Sorting the two
  /// uids alphabetically before joining means the id is identical regardless
  /// of which side initiates the chat — one thread per pair across every
  /// post they ever do together.
  static String pairChatId(String a, String b) {
    final sorted = [a, b]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  Stream<List<Chat>> watchChats(String uid) {
    return _col
        .where('participants', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => _chat(d.id, d.data())).toList())
        .transform(
          StreamTransformer<List<Chat>, List<Chat>>.fromHandlers(
            handleError: (_, _, sink) => sink.add(const <Chat>[]),
          ),
        );
  }

  Stream<Chat?> watchChat(String chatId) {
    return _col
        .doc(chatId)
        .snapshots()
        .map((d) => d.exists ? _chat(d.id, d.data() ?? const {}) : null)
        .transform(
          StreamTransformer<Chat?, Chat?>.fromHandlers(
            handleError: (_, _, sink) => sink.add(null),
          ),
        );
  }

  /// Retry-aware messages stream.
  ///
  /// The underlying `snapshots()` listener can die (cancelled) when the chat
  /// doc is brand-new and Firestore replicas haven't caught up — the old
  /// `.transform(handleError)` approach swallowed the error and emitted `[]`
  /// but never re-subscribed, so subsequent writes never reached the UI until
  /// the screen was popped and pushed again.
  ///
  /// This implementation resubscribes up to 5 times with backoff. Once the
  /// stream is healthy and emits, the attempt counter resets to 0 so a
  /// long-lived chat doesn't slowly exhaust the retry budget. After all
  /// retries fail we yield an empty list and return — caller renders an
  /// empty state.
  ///
  /// On a healthy stream this never loops: `await for` blocks on
  /// `snapshots()` indefinitely until either the consumer cancels (provider
  /// dispose) or Firestore closes the channel. No retry runs while the
  /// inner stream is producing events.
  Stream<List<Message>> watchMessages(String chatId) async* {
    const maxRetries = 5;
    var attempt = 0;
    while (attempt < maxRetries) {
      try {
        final stream = _col
            .doc(chatId)
            .collection('messages')
            .orderBy('sentAt')
            .snapshots();
        await for (final snap in stream) {
          // Reset on every successful event — a long-lived healthy stream
          // shouldn't burn through its retry budget over hours of use.
          attempt = 0;
          yield snap.docs.map((d) => _msg(d.id, d.data())).toList();
        }
        // Inner stream closed cleanly (no error). Done.
        return;
      } catch (_) {
        attempt++;
        if (attempt >= maxRetries) {
          yield const <Message>[];
          return;
        }
        await Future<void>.delayed(Duration(milliseconds: 300 * attempt));
        // Loop and re-subscribe.
      }
    }
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderUid,
    required String text,
    String? imageUrl,
    String? replyToMessageId,
    String? replyToPreview,
    bool isSystem = false,
  }) async {
    final batch = _db.batch();
    final msgRef = _col.doc(chatId).collection('messages').doc();
    batch.set(msgRef, {
      'senderUid': senderUid,
      'text': text,
      // Using collection-if instead of `?value` null-aware element: the
      // null-aware form compiles to JS that throws LegacyJavaScriptObject
      // type errors at async return boundaries on Flutter Web (DDC).
      // ignore: use_null_aware_elements
      if (imageUrl != null) 'imageUrl': imageUrl,
      // ignore: use_null_aware_elements
      if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
      // ignore: use_null_aware_elements
      if (replyToPreview != null) 'replyToPreview': replyToPreview,
      'sentAt': FieldValue.serverTimestamp(),
      // Sender always counts as having read their own message — keeps the
      // "Sent" vs "Seen" check simple in the UI (length > 1 == seen).
      'readBy': [senderUid],
      'isSystem': isSystem,
    });
    final preview = imageUrl != null && text.isEmpty ? '[Photo]' : text;
    batch.set(_col.doc(chatId), {
      'lastMessage': preview,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> clearMessages(String chatId) async {
    final msgs = await _col.doc(chatId).collection('messages').get();
    if (msgs.docs.isEmpty) {
      // Still reset the chat preview so UI updates immediately.
      await _col.doc(chatId).set({
        'lastMessage': '',
        'lastMessageAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }
    // For MVP a single batch is fine (Firestore caps at 500 ops). If the
    // collection ever grows larger we can chunk in 400-doc slices.
    final batch = _db.batch();
    for (final d in msgs.docs) {
      batch.delete(d.reference);
    }
    batch.set(_col.doc(chatId), {
      'lastMessage': '',
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> deleteChat(String chatId) async {
    // Firestore caps a single batch at 500 ops. Chunk the messages
    // subcollection into 400-doc slices to stay safely under the limit and
    // tolerate chats with long message history.
    const chunkSize = 400;
    final msgsCol = _col.doc(chatId).collection('messages');
    while (true) {
      final slice = await msgsCol.limit(chunkSize).get();
      if (slice.docs.isEmpty) break;
      final batch = _db.batch();
      for (final d in slice.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
      if (slice.docs.length < chunkSize) break;
    }
    await _col.doc(chatId).delete();
  }

  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String newText,
  }) async {
    await _col.doc(chatId).collection('messages').doc(messageId).update({
      'text': newText,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    // Soft delete: keep doc + readBy intact so ordering and read-receipt
    // history survive. UI renders a "Message deleted" tombstone.
    await _col.doc(chatId).collection('messages').doc(messageId).update({
      'text': '',
      'imageUrl': null,
      'deleted': true,
    });
  }

  Future<void> markMessagesRead({
    required String chatId,
    required String uid,
    required List<String> messageIds,
  }) async {
    if (messageIds.isEmpty) return;
    // Firestore caps a single batch at 500 ops. The chat screen typically
    // marks <50 ids at a time, but chunk to stay safe.
    const chunkSize = 400;
    for (var i = 0; i < messageIds.length; i += chunkSize) {
      final slice = messageIds.sublist(
        i,
        i + chunkSize > messageIds.length ? messageIds.length : i + chunkSize,
      );
      final batch = _db.batch();
      for (final id in slice) {
        batch.update(_col.doc(chatId).collection('messages').doc(id), {
          'readBy': FieldValue.arrayUnion([uid]),
        });
      }
      await batch.commit();
    }
  }

  Future<Chat> openOrCreate({
    required String postId,
    required String customerUid,
    required String mechanicUid,
  }) async {
    // Chat id is now per customer-mechanic pair (not per post). `postId` is
    // still stored on the doc as a pointer to the latest post that triggered
    // the chat, but it no longer participates in the id.
    final id = pairChatId(customerUid, mechanicUid);
    final ref = _col.doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(ref, {
          'participants': [customerUid, mechanicUid],
          'postId': postId,
          'lastMessage': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Idempotent re-call: only refresh the pointer to the latest post.
        // DON'T touch lastMessage / lastMessageAt — that would reset unread
        // state for the other participant.
        tx.update(ref, {'postId': postId});
      }
    });
    final fresh = await ref.get();
    return _chat(fresh.id, fresh.data() ?? {});
  }

  Chat _chat(String id, Map<String, dynamic> d) {
    DateTime ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    return Chat(
      id: id,
      participants: (d['participants'] as List?)?.cast<String>() ?? const [],
      lastMessage: d['lastMessage'] as String? ?? '',
      lastMessageAt: ts(d['lastMessageAt']),
      postId: d['postId'] as String?,
    );
  }

  Message _msg(String id, Map<String, dynamic> d) {
    DateTime ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    DateTime? tsOpt(dynamic v) => v is Timestamp ? v.toDate() : null;
    return Message(
      id: id,
      senderUid: d['senderUid'] as String? ?? '',
      text: d['text'] as String? ?? '',
      sentAt: ts(d['sentAt']),
      imageUrl: d['imageUrl'] as String?,
      readBy: (d['readBy'] as List?)?.cast<String>() ?? const [],
      replyToMessageId: d['replyToMessageId'] as String?,
      replyToPreview: d['replyToPreview'] as String?,
      deleted: d['deleted'] as bool? ?? false,
      editedAt: tsOpt(d['editedAt']),
      isSystem: d['isSystem'] as bool? ?? false,
    );
  }
}
