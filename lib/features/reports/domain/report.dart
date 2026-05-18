enum ReportReason {
  scam,
  harassment,
  fakeListing,
  other;

  String get id => name;
  String get label => switch (this) {
    ReportReason.scam => 'Scam or fraud',
    ReportReason.harassment => 'Harassment',
    ReportReason.fakeListing => 'Fake listing',
    ReportReason.other => 'Other',
  };
}

class NewReport {
  final ReportReason reason;
  final String details;
  final String? subjectUid;
  final String? postId;
  const NewReport({
    required this.reason,
    required this.details,
    this.subjectUid,
    this.postId,
  });
}
