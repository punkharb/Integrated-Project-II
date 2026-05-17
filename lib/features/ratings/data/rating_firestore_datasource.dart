import 'package:cloud_firestore/cloud_firestore.dart';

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
  }) async {
    await _db.collection('ratings').add({
      'jobId': jobId,
      'fromUid': fromUid,
      'toUid': toUid,
      'stars': stars,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
