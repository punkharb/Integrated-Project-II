enum ReportReason {
  scam,
  notAsDescribed,
  harassment,
  unsafe,
  spam,
  other;

  String get id => name;
  String get label => switch (this) {
    ReportReason.scam => 'Suspected scam',
    ReportReason.notAsDescribed => 'Item not as described',
    ReportReason.harassment => 'Harassment or abuse',
    ReportReason.unsafe => 'Unsafe repair / safety',
    ReportReason.spam => 'Spam or duplicate post',
    ReportReason.other => 'Something else',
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
