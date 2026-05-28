class Rating {
  final String id;
  final String jobId;
  final String fromUid;
  final String toUid;
  final int stars;
  final String comment;
  final List<String> tags;
  final DateTime createdAt;
  const Rating({
    required this.id,
    required this.jobId,
    required this.fromUid,
    required this.toUid,
    required this.stars,
    required this.comment,
    required this.createdAt,
    this.tags = const [],
  });
}

/// Canonical tag catalog shown on the rating sheet. Stored on the
/// rating doc as the tag id; UI uses [ratingTagLabel] to render the
/// human label.
const List<Map<String, String>> kRatingTags = [
  {'id': 'on_time', 'label': 'On time'},
  {'id': 'clear_pricing', 'label': 'Clear pricing'},
  {'id': 'great_communicator', 'label': 'Great communicator'},
  {'id': 'fair_quote', 'label': 'Fair quote'},
  {'id': 'fast_work', 'label': 'Fast work'},
  {'id': 'friendly', 'label': 'Friendly'},
  {'id': 'clean_repair', 'label': 'Clean repair'},
  {'id': 'would_recommend', 'label': 'Would recommend'},
];

String ratingTagLabel(String id) {
  for (final t in kRatingTags) {
    if (t['id'] == id) return t['label']!;
  }
  return id;
}
