import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/job_repository_impl.dart';
import '../domain/job.dart';
import '../domain/job_repository.dart';

final jobRepositoryProvider = Provider<JobRepository>(
  (_) => JobRepositoryImpl(),
);

final myJobsProvider = StreamProvider.autoDispose.family<List<Job>, String>((
  ref,
  uid,
) {
  return ref.watch(jobRepositoryProvider).watchMyJobs(uid);
});

final jobByIdProvider = StreamProvider.autoDispose.family<Job?, String>((
  ref,
  id,
) {
  return ref.watch(jobRepositoryProvider).watchJob(id);
});
