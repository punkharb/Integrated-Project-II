import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/post.dart';
import '../domain/post_repository.dart';
import '../domain/post_status.dart';

class PostFirestoreDatasource {
  PostFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('posts');

  Stream<List<Post>> watchFeed(FeedFilter filter) {
    Query<Map<String, dynamic>> q = _col;
    if (filter.status != null) {
      q = q.where('status', isEqualTo: filter.status!.id);
    }
    if (filter.category != null) {
      q = q.where('category', isEqualTo: filter.category!.id);
    }
    if (filter.city != null && filter.city!.isNotEmpty) {
      q = q.where('city', isEqualTo: filter.city);
    }
    q = q.orderBy('createdAt', descending: true).limit(50);
    return q
        .snapshots()
        .map((s) => s.docs.map((d) => _fromDoc(d.id, d.data())).toList())
        .handleError((_) {});
  }

  Stream<List<Post>> watchMyPosts(String ownerUid) {
    return _col
        .where('ownerUid', isEqualTo: ownerUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => _fromDoc(d.id, d.data())).toList())
        .handleError((_) {});
  }

  /// Streams a user's completed deals — posts with `status == done` where the
  /// user is either the owner or the matched mechanic. Mirrors the eco
  /// datasource's two-query merge so the History list matches the
  /// "deals done" count. Deduped by post id, sorted newest-first by
  /// `updatedAt` (completion time).
  Stream<List<Post>> watchCompletedDeals(String uid) {
    final asOwner = _col
        .where('ownerUid', isEqualTo: uid)
        .where('status', isEqualTo: PostStatus.done.id)
        .snapshots();
    final asMechanic = _col
        .where('matchedMechanicUid', isEqualTo: uid)
        .where('status', isEqualTo: PostStatus.done.id)
        .snapshots();

    return _combine([asOwner, asMechanic]).map((snaps) {
      final byId = <String, Post>{};
      for (final s in snaps) {
        for (final d in s.docs) {
          byId[d.id] = _fromDoc(d.id, d.data());
        }
      }
      final list = byId.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Stream<List<QuerySnapshot<Map<String, dynamic>>>> _combine(
    List<Stream<QuerySnapshot<Map<String, dynamic>>>> sources,
  ) async* {
    final latest = List<QuerySnapshot<Map<String, dynamic>>?>.filled(
      sources.length,
      null,
    );
    final controller =
        StreamController<List<QuerySnapshot<Map<String, dynamic>>>>();
    final subs = <StreamSubscription>[];
    for (var i = 0; i < sources.length; i++) {
      subs.add(
        sources[i].listen((snap) {
          latest[i] = snap;
          if (latest.every((s) => s != null)) {
            controller.add(latest.cast<QuerySnapshot<Map<String, dynamic>>>());
          }
        }, onError: controller.addError),
      );
    }
    controller.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
    };
    yield* controller.stream.handleError((_) {});
  }

  Stream<Post?> watchPost(String id) {
    return _col
        .doc(id)
        .snapshots()
        .map((d) => d.data() == null ? null : _fromDoc(d.id, d.data()!))
        .handleError((_) {});
  }

  Future<Post> create({
    required String ownerUid,
    required NewPostDraft draft,
  }) async {
    final ref = _col.doc();
    final data = {
      'ownerUid': ownerUid,
      'title': draft.title,
      'description': draft.description,
      'category': draft.category.id,
      'tagId': draft.tagId,
      'photos': draft.photos,
      'priceMin': draft.priceMin,
      'priceMax': draft.priceMax,
      'city': draft.city,
      'status': PostStatus.open.id,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(data);
    final fetched = await ref.get();
    return _fromDoc(fetched.id, fetched.data()!);
  }

  Future<void> updateStatus(String id, PostStatus next) async {
    await _col.doc(id).update({
      'status': next.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> attachPhotos(String id, List<String> urls) async {
    await _col.doc(id).update({
      'photos': urls,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> update(String id, NewPostDraft draft) async {
    await _col.doc(id).update({
      'title': draft.title,
      'description': draft.description,
      'category': draft.category.id,
      'tagId': draft.tagId,
      'priceMin': draft.priceMin,
      'priceMax': draft.priceMax,
      'city': draft.city,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Atomically transitions the post from [open] → [matched] and creates the
  /// corresponding job document in a single Firestore transaction.
  /// Throws [StateError] if the post is no longer open (concurrent accept).
  Future<void> acceptAndCreateJob({
    required String postId,
    required String mechanicUid,
    required String customerUid,
    required String title,
    required double agreedPrice,
  }) async {
    final postRef = _col.doc(postId);
    final jobRef = _db.collection('jobs').doc();

    await _db.runTransaction((tx) async {
      final snap = await tx.get(postRef);
      final data = snap.data() ?? {};
      if (data['status'] != PostStatus.open.id) {
        throw StateError('Post is no longer open — already accepted.');
      }
      tx.update(postRef, {
        'matchedMechanicUid': mechanicUid,
        'status': PostStatus.matched.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(jobRef, {
        'postId': postId,
        'customerUid': customerUid,
        'mechanicUid': mechanicUid,
        'title': title,
        'agreedPrice': agreedPrice,
        'status': 'matched',
        'customerConfirmedDone': false,
        'mechanicConfirmedDone': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Post _fromDoc(String id, Map<String, dynamic> d) {
    DateTime ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    return Post(
      id: id,
      ownerUid: d['ownerUid'] as String? ?? '',
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      category: PostCategory.fromId(d['category'] as String?),
      tagId: d['tagId'] as String? ?? '',
      photos: (d['photos'] as List?)?.cast<String>() ?? const [],
      priceMin: (d['priceMin'] as num?)?.toDouble() ?? 0,
      priceMax: (d['priceMax'] as num?)?.toDouble() ?? 0,
      city: d['city'] as String? ?? '',
      status: PostStatus.fromId(d['status'] as String?),
      matchedMechanicUid: d['matchedMechanicUid'] as String?,
      createdAt: ts(d['createdAt']),
      updatedAt: ts(d['updatedAt']),
    );
  }
}
