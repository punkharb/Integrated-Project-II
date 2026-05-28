import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/eco_impact.dart';
import '../domain/eco_summary.dart';

/// Raw Firestore queries that back [EcoRepository].
///
/// Query semantics are identical to the pre-refactor implementation
/// that lived inline in `eco_controller.dart`:
///   * stream `posts where ownerUid == uid and status == 'done'`
///   * stream `posts where matchedMechanicUid == uid and status == 'done'`
///   * merge both streams, dedupe by doc id, then derive
///     `itemsSavedCount`, `co2SavedKg`, `itemsWeightKg` using
///     `ecoCo2For` / `ecoWeightFor` from the domain tag table.
class EcoFirestoreDatasource {
  EcoFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<EcoSummary> watchEcoForUid(String uid) {
    final asOwner = _db
        .collection('posts')
        .where('ownerUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();
    final asMechanic = _db
        .collection('posts')
        .where('matchedMechanicUid', isEqualTo: uid)
        .where('status', isEqualTo: 'done')
        .snapshots();

    return _combine([asOwner, asMechanic]).map((snaps) {
      // Dedupe by post id — a user can be both owner and matched
      // mechanic on the same doc in pathological cases, so a Map by
      // id is safer than a Set + parallel lookup.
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
    yield* controller.stream.handleError((_) {
      // swallow Firestore permission/index errors so eco card doesn't crash
    });
  }
}
