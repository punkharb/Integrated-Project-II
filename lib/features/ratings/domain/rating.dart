class Rating {
  final String id;
  final String jobId;
  final String fromUid;
  final String toUid;
  final int stars;
  final String comment;
  final DateTime createdAt;
  const Rating({
    required this.id,
    required this.jobId,
    required this.fromUid,
    required this.toUid,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });
}
