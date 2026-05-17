import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/job.dart';
import '../domain/job_status.dart';

class JobFirestoreDatasource {
  JobFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('jobs');

  Stream<List<Job>> watchMyJobs(String uid) {
    final asCustomer = _col
        .where('customerUid', isEqualTo: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
    final asMech = _col
        .where('mechanicUid', isEqualTo: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
    return _merge(asCustomer, asMech);
  }

  Stream<List<Job>> _merge(
    Stream<QuerySnapshot<Map<String, dynamic>>> a,
    Stream<QuerySnapshot<Map<String, dynamic>>> b,
  ) async* {
    List<Job> last = const [];
    await for (final pair in _combineLatest(a, b)) {
      final all = {for (final j in pair) j.id: j};
      last = all.values.toList()
        ..sort((x, y) => y.updatedAt.compareTo(x.updatedAt));
      yield last;
    }
  }

  Stream<List<Job>> _combineLatest(
    Stream<QuerySnapshot<Map<String, dynamic>>> a,
    Stream<QuerySnapshot<Map<String, dynamic>>> b,
  ) {
    final controller = StreamController<List<Job>>();
    QuerySnapshot<Map<String, dynamic>>? lastA;
    QuerySnapshot<Map<String, dynamic>>? lastB;

    void emit() {
      final docs = <DocumentSnapshot<Map<String, dynamic>>>[
        if (lastA != null) ...lastA!.docs,
        if (lastB != null) ...lastB!.docs,
      ];
      controller.add(
        docs.map((d) => _fromDoc(d.id, d.data() ?? const {})).toList(),
      );
    }

    final subA = a.listen((snap) {
      lastA = snap;
      emit();
    }, onError: controller.addError);
    final subB = b.listen((snap) {
      lastB = snap;
      emit();
    }, onError: controller.addError);
    controller.onCancel = () async {
      await subA.cancel();
      await subB.cancel();
    };
    return controller.stream;
  }

  Stream<Job?> watchJob(String id) {
    return _col
        .doc(id)
        .snapshots()
        .map((d) => d.data() == null ? null : _fromDoc(d.id, d.data()!));
  }

  Future<Job> create({
    required String postId,
    required String customerUid,
    required String mechanicUid,
    required String title,
    required double agreedPrice,
  }) async {
    final ref = _col.doc();
    final data = {
      'postId': postId,
      'customerUid': customerUid,
      'mechanicUid': mechanicUid,
      'title': title,
      'agreedPrice': agreedPrice,
      'status': JobStatus.matched.id,
      'customerConfirmedDone': false,
      'mechanicConfirmedDone': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(data);
    final got = await ref.get();
    return _fromDoc(got.id, got.data()!);
  }

  Future<void> updateStatus(String id, JobStatus next) async {
    await _col.doc(id).update({
      'status': next.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> confirmDone({
    required String id,
    required bool isCustomer,
  }) async {
    final field = isCustomer
        ? 'customerConfirmedDone'
        : 'mechanicConfirmedDone';
    await _db.runTransaction((tx) async {
      final ref = _col.doc(id);
      final snap = await tx.get(ref);
      final d = snap.data() ?? {};
      final other = isCustomer
          ? 'mechanicConfirmedDone'
          : 'customerConfirmedDone';
      final shouldFinish = (d[other] as bool? ?? false);
      tx.update(ref, {
        field: true,
        if (shouldFinish) 'status': JobStatus.done.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Job _fromDoc(String id, Map<String, dynamic> d) {
    DateTime ts(dynamic v) => v is Timestamp ? v.toDate() : DateTime.now();
    return Job(
      id: id,
      postId: d['postId'] as String? ?? '',
      customerUid: d['customerUid'] as String? ?? '',
      mechanicUid: d['mechanicUid'] as String? ?? '',
      title: d['title'] as String? ?? '',
      agreedPrice: (d['agreedPrice'] as num?)?.toDouble() ?? 0,
      status: JobStatus.fromId(d['status'] as String?),
      customerConfirmedDone: d['customerConfirmedDone'] as bool? ?? false,
      mechanicConfirmedDone: d['mechanicConfirmedDone'] as bool? ?? false,
      createdAt: ts(d['createdAt']),
      updatedAt: ts(d['updatedAt']),
    );
  }
}
