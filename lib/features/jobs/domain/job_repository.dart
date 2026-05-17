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
}
