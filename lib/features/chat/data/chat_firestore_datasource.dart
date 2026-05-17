import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/chat.dart';
import '../domain/message.dart';

class ChatFirestoreDatasource {
  ChatFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('chats');

  Stream<List<Chat>> watchChats(String uid) {
    return _col
        .where('participants', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => _chat(d.id, d.data())).toList())
        .handleError((_) {});
  }

  Stream<List<Message>> watchMessages(String chatId) {
    return _col
        .doc(chatId)
        .collection('messages')
        .orderBy('sentAt')
        .snapshots()
        .map((s) => s.docs.map((d) => _msg(d.id, d.data())).toList())
        .handleError((_) {});
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderUid,
    required String text,
  }) async {
    final batch = _db.batch();
    final msgRef = _col.doc(chatId).collection('messages').doc();
    batch.set(msgRef, {
      'senderUid': senderUid,
      'text': text,
      'sentAt': FieldValue.serverTimestamp(),
    });
    batch.set(_col.doc(chatId), {
      'lastMessage': text,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<Chat> openOrCreate({
    required String postId,
    required String customerUid,
    required String mechanicUid,
  }) async {
    final id = '${postId}_${customerUid}_$mechanicUid';
    final ref = _col.doc(id);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'participants': [customerUid, mechanicUid],
        'postId': postId,
        'lastMessage': '',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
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
    return Message(
      id: id,
      senderUid: d['senderUid'] as String? ?? '',
      text: d['text'] as String? ?? '',
      sentAt: ts(d['sentAt']),
    );
  }
}
