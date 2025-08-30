import 'dart:async';

/// A simple event bus to allow components to communicate without direct references
class EventBus {
  static final EventBus _instance = EventBus._internal();
  factory EventBus() => _instance;
  EventBus._internal();
  
  // Stream controller for chat events
  final _chatEventsController = StreamController<ChatEvent>.broadcast();
  
  // Stream controller for settings events
  final _settingsEventsController = StreamController<SettingsEvent>.broadcast();
  
  // Stream controller for project events
  final _projectEventsController = StreamController<ProjectEvent>.broadcast();
  
  // Stream for chat events
  Stream<ChatEvent> get chatEvents => _chatEventsController.stream;
  
  // Stream for settings events
  Stream<SettingsEvent> get settingsEvents => _settingsEventsController.stream;
  
  // Stream for project events
  Stream<ProjectEvent> get projectEvents => _projectEventsController.stream;
  
  // Fire a chat event
  void fireChatEvent(ChatEvent event) {
    _chatEventsController.add(event);
  }
  
  // Fire a settings event
  void fireSettingsEvent(SettingsEvent event) {
    _settingsEventsController.add(event);
  }
  
  // Fire a project event
  void fireProjectEvent(ProjectEvent event) {
    _projectEventsController.add(event);
  }
  
  // Dispose
  void dispose() {
    _chatEventsController.close();
    _settingsEventsController.close();
    _projectEventsController.close();
  }
}

/// Base class for chat events
abstract class ChatEvent {
  const ChatEvent();
}

/// Base class for settings events
abstract class SettingsEvent {
  const SettingsEvent();
}

/// Event fired when settings are updated
class SettingsUpdatedEvent extends SettingsEvent {
  final String? modelName;
  final String? siliconflowApiKey;
  
  const SettingsUpdatedEvent({
    this.modelName,
    this.siliconflowApiKey,
  });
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

/// Event fired when a chat title is automatically updated
class ChatTitleUpdatedEvent extends ChatEvent {
  final String chatId;
  final String newTitle;
  
  const ChatTitleUpdatedEvent({
    required this.chatId,
    required this.newTitle,
  });
}

/// Base class for project events
abstract class ProjectEvent {
  const ProjectEvent();
}

/// Event fired when a project is deleted
class ProjectDeletedEvent extends ProjectEvent {
  final String projectId;
  
  const ProjectDeletedEvent({
    required this.projectId,
  });
}

/// Event fired when a project is renamed
class ProjectRenamedEvent extends ProjectEvent {
  final String oldProjectId;
  final String newProjectId;
  final String newTitle;
  
  const ProjectRenamedEvent({
    required this.oldProjectId,
    required this.newProjectId,
    required this.newTitle,
  });
}

