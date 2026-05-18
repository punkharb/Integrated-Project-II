import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/report.dart';

class ReportFirestoreDatasource {
  ReportFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> submit({
    required String reporterUid,
    required NewReport report,
  }) async {
    await _db.collection('reports').add({
      'reporterUid': reporterUid,
      'reason': report.reason.id,
      'details': report.details.trim(),
      'subjectUid': report.subjectUid,
      'postId': report.postId,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'open',
    });
  }
}
