import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/job_repository_impl.dart';
import '../domain/job.dart';
import '../domain/job_repository.dart';

part 'job_providers.g.dart';

@Riverpod(keepAlive: true)
JobRepository jobRepository(JobRepositoryRef ref) => JobRepositoryImpl();

@riverpod
Stream<List<Job>> myJobs(MyJobsRef ref, String uid) =>
    ref.watch(jobRepositoryProvider).watchMyJobs(uid);

@riverpod
Stream<Job?> jobById(JobByIdRef ref, String id) =>
    ref.watch(jobRepositoryProvider).watchJob(id);
