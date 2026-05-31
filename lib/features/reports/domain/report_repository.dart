import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'report.dart';

abstract class ReportRepository {
  Future<Either<Failure, Unit>> submit({
    required String reporterUid,
    required NewReport report,
  });
}
