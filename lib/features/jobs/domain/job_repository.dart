import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'job.dart';
import 'job_status.dart';

abstract class JobRepository {
  Stream<List<Job>> watchMyJobs(String uid);
  Stream<Job?> watchJob(String id);
  Future<Either<Failure, Unit>> startWork(String id);
  Future<Either<Failure, Unit>> confirmDone({
    required String id,
    required bool isCustomer,
  });
  Future<Either<Failure, Unit>> cancel(String id);
  Future<Either<Failure, Job>> createFromMatch({
    required String postId,
    required String customerUid,
    required String mechanicUid,
    required String title,
    required double agreedPrice,
  });
  Future<Either<Failure, Unit>> updateStatus(String id, JobStatus next);

  /// One-shot lookup for the most recently updated job between two users
  /// whose status is `matched` or `in_progress`. Either user may be the
  /// customer; either may be the mechanic. Returns `Right(null)` when no
  /// active job exists.
  Future<Either<Failure, String?>> latestActiveJobBetween(
    String uidA,
    String uidB,
  );

  /// One-shot lookup for ALL jobs between two users whose status is
  /// `matched` or `in_progress`, regardless of who is customer vs mechanic.
  /// Sorted by `updatedAt` desc, deduped by id. Returns an empty list when
  /// no active jobs exist.
  Future<Either<Failure, List<Job>>> activeJobsBetween(
    String uidA,
    String uidB,
  );
}
