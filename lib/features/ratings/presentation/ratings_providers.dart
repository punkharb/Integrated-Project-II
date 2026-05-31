import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/rating_firestore_datasource.dart';
import '../data/rating_repository_impl.dart';
import '../domain/rating.dart';
import '../domain/rating_repository.dart';

part 'ratings_providers.g.dart';

@Riverpod(keepAlive: true)
RatingFirestoreDatasource ratingDatasource(RatingDatasourceRef ref) =>
    RatingFirestoreDatasource();

@Riverpod(keepAlive: true)
RatingRepository ratingRepository(RatingRepositoryRef ref) =>
    RatingRepositoryImpl(ds: ref.watch(ratingDatasourceProvider));

@riverpod
Stream<List<Rating>> ratingsForUid(RatingsForUidRef ref, String uid) =>
    ref.watch(ratingRepositoryProvider).watchForUid(uid);

/// Returns whether [fromUid] has already submitted a rating for [jobId].
/// Resolves to false on any error so the UI degrades gracefully.
@riverpod
Future<bool> hasRated(
  HasRatedRef ref,
  ({String jobId, String fromUid}) args,
) async {
  final result = await ref
      .watch(ratingRepositoryProvider)
      .hasRated(jobId: args.jobId, fromUid: args.fromUid);
  return result.fold((_) => false, (v) => v);
}
