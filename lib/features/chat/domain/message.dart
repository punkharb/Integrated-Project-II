class Message {
  final String id;
  final String senderUid;
  final String text;
  final DateTime sentAt;
  const Message({
    required this.id,
    required this.senderUid,
    required this.text,
    required this.sentAt,
  });
}
