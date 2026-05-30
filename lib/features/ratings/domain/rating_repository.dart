import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'rating.dart';

abstract class RatingRepository {
  Future<Either<Failure, Unit>> submit({
    required String jobId,
    required String fromUid,
    required String toUid,
    required int stars,
    required String comment,
    List<String> tags,
  });

  Stream<List<Rating>> watchForUid(String uid);

  Future<Either<Failure, bool>> hasRated({
    required String jobId,
    required String fromUid,
  });
}
