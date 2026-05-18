enum JobStatus {
  matched,
  inProgress,
  done,
  cancelled;

  String get id => switch (this) {
    JobStatus.matched => 'matched',
    JobStatus.inProgress => 'in_progress',
    JobStatus.done => 'done',
    JobStatus.cancelled => 'cancelled',
  };

  String get label => switch (this) {
    JobStatus.matched => 'Matched',
    JobStatus.inProgress => 'In progress',
    JobStatus.done => 'Done',
    JobStatus.cancelled => 'Cancelled',
  };

  static JobStatus fromId(String? v) {
    return JobStatus.values.firstWhere(
      (s) => s.id == v,
      orElse: () => JobStatus.matched,
    );
  }
}
