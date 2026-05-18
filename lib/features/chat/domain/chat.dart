class Chat {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageAt;
  final String? postId;
  const Chat({
    required this.id,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageAt,
    this.postId,
  });
}
