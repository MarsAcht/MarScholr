import 'package:app/features/chat/presentation/widgets/chat_widget.dart';

/// Model class for storing chat history
class ChatHistoryEntry {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime lastModified;
  final List<ChatMessage> messages;

  ChatHistoryEntry({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.lastModified,
    required this.messages,
  });

  /// Create a new chat history entry with default values
  factory ChatHistoryEntry.create({
    String? id,
    String? title,
    List<ChatMessage>? messages,
  }) {
    final now = DateTime.now();
    return ChatHistoryEntry(
      id: id ?? now.millisecondsSinceEpoch.toString(),
      title: title ?? 'Chat ${now.toString().substring(0, 16)}',
      createdAt: now,
      lastModified: now,
      messages: messages ?? [],
    );
  }

  /// Create chat history from JSON map
  factory ChatHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ChatHistoryEntry(
      id: json['id'],
      title: json['title'],
      createdAt: DateTime.parse(json['createdAt']),
      lastModified: DateTime.parse(json['lastModified']),
      messages: (json['messages'] as List)
          .map((msg) => ChatMessage(
                text: msg['text'],
                isUser: msg['isUser'],
                timestamp: DateTime.parse(msg['timestamp']),
              ))
          .toList(),
    );
  }

  /// Convert chat history to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'lastModified': lastModified.toIso8601String(),
      'messages': messages
          .map((msg) => {
                'text': msg.text,
                'isUser': msg.isUser,
                'timestamp': msg.timestamp.toIso8601String(),
              })
          .toList(),
    };
  }

  /// Create a copy of chat history with some changes
  ChatHistoryEntry copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? lastModified,
    List<ChatMessage>? messages,
  }) {
    return ChatHistoryEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
      messages: messages ?? this.messages,
    );
  }

  /// Update the last modified time
  ChatHistoryEntry updateLastModified() {
    return copyWith(lastModified: DateTime.now());
  }
}
