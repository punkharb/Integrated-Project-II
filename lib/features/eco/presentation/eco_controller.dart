import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EcoSummary {
  final int itemsSavedCount;
  final double co2SavedKg;
  const EcoSummary({required this.itemsSavedCount, required this.co2SavedKg});

  static const empty = EcoSummary(itemsSavedCount: 0, co2SavedKg: 0);
}

const double kCo2PerItemKg = 5.0;

final ecoForUidProvider = StreamProvider.autoDispose.family<EcoSummary, String>(
  (ref, uid) {
    final db = FirebaseFirestore.instance;

    final postsDone = db
        .collection('posts')
        .where('ownerUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();
    final jobsCustomer = db
        .collection('jobs')
        .where('customerUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();
    final jobsMechanic = db
        .collection('jobs')
        .where('mechanicUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();

    return _combine([postsDone, jobsCustomer, jobsMechanic]).map((snaps) {
      final ids = <String>{};
      for (final s in snaps) {
        for (final d in s.docs) {
          ids.add(d.id);
        }
      }
      final count = ids.length;
      return EcoSummary(
        itemsSavedCount: count,
        co2SavedKg: count * kCo2PerItemKg,
      );
    });
  },
);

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
  yield* controller.stream.handleError((_) {
    // swallow Firestore permission/index errors so eco card doesn't crash
  });
}
