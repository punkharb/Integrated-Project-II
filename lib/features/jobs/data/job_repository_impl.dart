import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/job.dart';
import '../domain/job_repository.dart';
import '../domain/job_status.dart';
import 'job_firestore_datasource.dart';

class JobRepositoryImpl implements JobRepository {
  JobRepositoryImpl({JobFirestoreDatasource? ds})
    : _ds = ds ?? JobFirestoreDatasource();

  final JobFirestoreDatasource _ds;

  @override
  Stream<List<Job>> watchMyJobs(String uid) => _ds.watchMyJobs(uid);

  @override
  Stream<Job?> watchJob(String id) => _ds.watchJob(id);

  @override
  Future<Either<Failure, Unit>> startWork(String id) async {
    try {
      await _ds.updateStatus(id, JobStatus.inProgress);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> confirmDone({
    required String id,
    required bool isCustomer,
  }) async {
    try {
      await _ds.confirmDone(id: id, isCustomer: isCustomer);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancel(String id) async {
    try {
      await _ds.updateStatus(id, JobStatus.cancelled);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Job>> createFromMatch({
    required String postId,
    required String customerUid,
    required String mechanicUid,
    required String title,
    required double agreedPrice,
  }) async {
    try {
      final job = await _ds.create(
        postId: postId,
        customerUid: customerUid,
        mechanicUid: mechanicUid,
        title: title,
        agreedPrice: agreedPrice,
      );
      return Right(job);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateStatus(String id, JobStatus next) async {
    try {
      await _ds.updateStatus(id, next);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, String?>> latestActiveJobBetween(
    String uidA,
    String uidB,
  ) async {
    try {
      final id = await _ds.latestActiveJobBetween(uidA, uidB);
      return Right(id);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, List<Job>>> activeJobsBetween(
    String uidA,
    String uidB,
  ) async {
    try {
      final jobs = await _ds.activeJobsBetween(uidA, uidB);
      return Right(jobs);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
