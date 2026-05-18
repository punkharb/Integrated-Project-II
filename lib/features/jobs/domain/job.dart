import 'job_status.dart';

class Job {
  final String id;
  final String postId;
  final String customerUid;
  final String mechanicUid;
  final String title;
  final double agreedPrice;
  final JobStatus status;
  final bool customerConfirmedDone;
  final bool mechanicConfirmedDone;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Job({
    required this.id,
    required this.postId,
    required this.customerUid,
    required this.mechanicUid,
    required this.title,
    required this.agreedPrice,
    required this.status,
    required this.customerConfirmedDone,
    required this.mechanicConfirmedDone,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get bothConfirmed => customerConfirmedDone && mechanicConfirmedDone;
}
