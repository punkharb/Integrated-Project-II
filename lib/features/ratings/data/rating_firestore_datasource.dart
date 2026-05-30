import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/rating.dart';

class RatingFirestoreDatasource {
  RatingFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> submit({
    required String jobId,
    required String fromUid,
    required String toUid,
    required int stars,
    required String comment,
    List<String> tags = const [],
  }) async {
    await _db.collection('ratings').add({
      'jobId': jobId,
      'fromUid': fromUid,
      'toUid': toUid,
      'stars': stars,
      'comment': comment.trim(),
      'tags': tags,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Returns true if [fromUid] has already submitted a rating for [jobId].
  Future<bool> hasRated({
    required String jobId,
    required String fromUid,
  }) async {
    final snap = await _db
        .collection('ratings')
        .where('jobId', isEqualTo: jobId)
        .where('fromUid', isEqualTo: fromUid)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  /// Streams the latest 20 reviews this uid has received.
  /// Rules: `ratings.read: if isAuthed()` (public to any signed-in user).
  Stream<List<Rating>> watchForToUid(String uid) {
    return _db
        .collection('ratings')
        .where('toUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) {
            final data = d.data();
            final ts = data['createdAt'];
            final rawTags = data['tags'];
            final tags = rawTags is List
                ? rawTags.whereType<String>().toList(growable: false)
                : const <String>[];
            return Rating(
              id: d.id,
              jobId: data['jobId'] as String? ?? '',
              fromUid: data['fromUid'] as String? ?? '',
              toUid: data['toUid'] as String? ?? '',
              stars: (data['stars'] as num?)?.toInt() ?? 0,
              comment: data['comment'] as String? ?? '',
              tags: tags,
              createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
            );
          }).toList(),
        )
        .handleError((_) {});
  }
}
