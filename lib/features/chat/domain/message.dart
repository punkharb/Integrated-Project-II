class Message {
  final String id;
  final String senderUid;
  final String text;
  final DateTime sentAt;
  final String? imageUrl;
  final List<String> readBy;
  final String? replyToMessageId;
  final String? replyToPreview;
  final bool deleted;
  final DateTime? editedAt;
  final bool isSystem;
  const Message({
    required this.id,
    required this.senderUid,
    required this.text,
    required this.sentAt,
    this.imageUrl,
    this.readBy = const [],
    this.replyToMessageId,
    this.replyToPreview,
    this.deleted = false,
    this.editedAt,
    this.isSystem = false,
  });
}
