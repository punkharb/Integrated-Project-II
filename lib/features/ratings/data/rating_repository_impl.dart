import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';
import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/rating.dart';
import '../domain/rating_repository.dart';
import 'rating_firestore_datasource.dart';

class RatingRepositoryImpl implements RatingRepository {
  RatingRepositoryImpl({RatingFirestoreDatasource? ds})
    : _ds = ds ?? RatingFirestoreDatasource();

  final RatingFirestoreDatasource _ds;

  @override
  Future<Either<Failure, Unit>> submit({
    required String jobId,
    required String fromUid,
    required String toUid,
    required int stars,
    required String comment,
    List<String> tags = const [],
  }) async {
    try {
      await _ds.submit(
        jobId: jobId,
        fromUid: fromUid,
        toUid: toUid,
        stars: stars,
        comment: comment,
        tags: tags,
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Stream<List<Rating>> watchForUid(String uid) => _ds.watchForToUid(uid);

  @override
  Future<Either<Failure, bool>> hasRated({
    required String jobId,
    required String fromUid,
  }) async {
    try {
      final result = await _ds.hasRated(jobId: jobId, fromUid: fromUid);
      return Right(result);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
