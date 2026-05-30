import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/rating_firestore_datasource.dart';
import '../data/rating_repository_impl.dart';
import '../domain/rating.dart';
import '../domain/rating_repository.dart';

final ratingDatasourceProvider = Provider<RatingFirestoreDatasource>(
  (_) => RatingFirestoreDatasource(),
);

final ratingRepositoryProvider = Provider<RatingRepository>(
  (ref) => RatingRepositoryImpl(ds: ref.watch(ratingDatasourceProvider)),
);

final ratingsForUidProvider = StreamProvider.autoDispose
    .family<List<Rating>, String>((ref, uid) {
      final repo = ref.watch(ratingRepositoryProvider);
      return repo.watchForUid(uid);
    });

/// Returns whether [fromUid] has already submitted a rating for [jobId].
/// Resolves to false on any error so the UI degrades gracefully.
final hasRatedProvider = FutureProvider.autoDispose
    .family<bool, ({String jobId, String fromUid})>((ref, args) async {
      final repo = ref.watch(ratingRepositoryProvider);
      final result = await repo.hasRated(
        jobId: args.jobId,
        fromUid: args.fromUid,
      );
      return result.fold((_) => false, (v) => v);
    });
