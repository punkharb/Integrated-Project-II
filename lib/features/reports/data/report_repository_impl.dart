import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';
import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/report.dart';
import '../domain/report_repository.dart';
import 'report_firestore_datasource.dart';

class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl({ReportFirestoreDatasource? ds})
    : _ds = ds ?? ReportFirestoreDatasource();

  final ReportFirestoreDatasource _ds;

  @override
  Future<Either<Failure, Unit>> submit({
    required String reporterUid,
    required NewReport report,
  }) async {
    try {
      await _ds.submit(reporterUid: reporterUid, report: report);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
