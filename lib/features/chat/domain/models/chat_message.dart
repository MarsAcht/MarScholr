
/// Model class for chat messages
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String id; // Unique identifier for each message

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    String? id,
  })  : timestamp = timestamp ?? DateTime.now(),
        id = id ?? '${DateTime.now().microsecondsSinceEpoch}_${text.hashCode}';
}
