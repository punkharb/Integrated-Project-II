import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/eco_impact.dart';

class EcoSummary {
  final int itemsSavedCount;
  final double co2SavedKg;
  final double itemsWeightKg;
  const EcoSummary({
    required this.itemsSavedCount,
    required this.co2SavedKg,
    required this.itemsWeightKg,
  });

  static const empty = EcoSummary(
    itemsSavedCount: 0,
    co2SavedKg: 0,
    itemsWeightKg: 0,
  );
}

/// Kept for legacy callers (leaderboard fallback). Real per-tag values
/// live in [kEcoCo2PerItemKg] / [ecoCo2For].
const double kCo2PerItemKg = 5.0;

/// Streams the eco contribution of a single user. After the cascade
/// landed in `JobFirestoreDatasource.confirmDone`, `posts.status == 'done'`
/// is the single source of truth — both customer (ownerUid) and mechanic
/// (matchedMechanicUid) get credit per post.
final ecoForUidProvider = StreamProvider.autoDispose.family<EcoSummary, String>(
  (ref, uid) {
    final db = FirebaseFirestore.instance;

    final asOwner = db
        .collection('posts')
        .where('ownerUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();
    final asMechanic = db
        .collection('posts')
        .where('matchedMechanicUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();

    return _combine([asOwner, asMechanic]).map((snaps) {
      // Dedupe by post id — a user can be both owner and matched mechanic
      // on the same doc in pathological cases, so a Map by id is safer
      // than a Set + parallel lookup.
      final byId = <String, Map<String, dynamic>>{};
      for (final s in snaps) {
        for (final d in s.docs) {
          byId[d.id] = d.data();
        }
      }
      double co2 = 0;
      double weight = 0;
      for (final data in byId.values) {
        final tag = data['tagId'] as String? ?? '';
        co2 += ecoCo2For(tag);
        weight += ecoWeightFor(tag);
      }
      return EcoSummary(
        itemsSavedCount: byId.length,
        co2SavedKg: co2,
        itemsWeightKg: weight,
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
