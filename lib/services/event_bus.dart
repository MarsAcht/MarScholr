import 'dart:async';

/// A simple event bus to allow components to communicate without direct references
class EventBus {
  static final EventBus _instance = EventBus._internal();
  factory EventBus() => _instance;
  EventBus._internal();
  
  // Stream controller for chat events
  final _chatEventsController = StreamController<ChatEvent>.broadcast();
  
  // Stream for chat events
  Stream<ChatEvent> get chatEvents => _chatEventsController.stream;
  
  // Fire a chat event
  void fireChatEvent(ChatEvent event) {
    _chatEventsController.add(event);
  }
  
  // Dispose
  void dispose() {
    _chatEventsController.close();
  }
}

/// Base class for chat events
abstract class ChatEvent {
  const ChatEvent();
}

/// Event fired when a chat is updated (message added, etc.)
class ChatUpdatedEvent extends ChatEvent {
  final String chatId;
  final int messageCount;
  
  const ChatUpdatedEvent({
    required this.chatId,
    required this.messageCount,
  });
}
