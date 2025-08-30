import 'package:flutter/material.dart';
import '../overlay_page.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/chat/domain/models/chat_history.dart';
import 'package:app/features/editor/presentation/pages/editor_page.dart';
import 'package:app/features/chat/presentation/pages/chat_page.dart';

/// Project overlay - shows a project editor with isolated state
class ProjectOverlay extends OverlayPage with UpdatableOverlay, PersistentOverlay {
  final Project project;
  
  ProjectOverlay({required this.project});
  
  @override
  String get id => 'project_${project.id}';
  
  @override
  String get title => project.title;
  
  @override
  Widget get icon => const Icon(Icons.description);
  
  @override
  bool get removable => true;
  
  @override
  int get priority => 100; // Removable tabs start at 100
  
  @override
  Widget buildContent(BuildContext context) {
    return EditorPage(
      key: ValueKey('project-editor-${project.id}'),
      project: project,
    );
  }
  
  @override
  String getStateKey() => 'project-state-${project.id}';
  
  @override
  bool matches(Map<String, dynamic> params) {
    final projectId = params['projectId'] as String?;
    return projectId == project.id;
  }
  
  @override
  void onUpdate(Map<String, dynamic> params) {
    debugPrint('ProjectOverlay: Update called for project ${project.id}');
  }
}

/// Chat overlay - shows a chat conversation with state preservation
class ChatOverlay extends OverlayPage with UpdatableOverlay, PersistentOverlay, SearchableOverlay {
  ChatHistoryEntry _chatHistory;
  
  ChatOverlay({required ChatHistoryEntry chatHistory}) : _chatHistory = chatHistory;
  
  @override
  String get id => 'chat_${_chatHistory.id}';
  
  @override
  String get title => _chatHistory.title;
  
  @override
  Widget get icon => const Icon(Icons.chat_bubble);
  
  @override
  bool get removable => true;
  
  @override
  int get priority => 200; // Chat tabs have lower priority than project tabs
  
  @override
  Widget buildContent(BuildContext context) {
    return ChatPage(
      key: ValueKey('chat-page-${_chatHistory.id}'),
      chatId: _chatHistory.id,
      chatTitle: _chatHistory.title,
    );
  }
  
  @override
  String getStateKey() => 'chat-state-${_chatHistory.id}';
  
  @override
  bool matches(Map<String, dynamic> params) {
    final chatId = params['chatId'] as String?;
    return chatId == _chatHistory.id;
  }
  
  @override
  void onUpdate(Map<String, dynamic> params) {
    final newChatHistory = params['chatHistory'] as ChatHistoryEntry?;
    final newTitle = params['title'] as String?;
    
    if (newChatHistory != null) {
      _chatHistory = newChatHistory;
    } else if (newTitle != null && newTitle != _chatHistory.title) {
      _chatHistory = _chatHistory.copyWith(title: newTitle);
    }
  }
  
  @override
  void search(String query) {
    debugPrint('ChatOverlay: Searching for "$query" in chat ${_chatHistory.id}');
  }
  
  @override
  void clearSearch() {
    debugPrint('ChatOverlay: Clearing search in chat ${_chatHistory.id}');
  }
  
  /// Get the current chat history
  ChatHistoryEntry get chatHistory => _chatHistory;
}

/// Factory for creating project overlays
class ProjectOverlayFactory extends OverlayFactory {
  @override
  String get type => 'project';
  
  @override
  OverlayPage create(Map<String, dynamic> params) {
    final project = params['project'] as Project?;
    if (project == null) {
      throw ArgumentError('Project parameter is required for ProjectOverlay');
    }
    return ProjectOverlay(project: project);
  }
}

/// Factory for creating chat overlays
class ChatOverlayFactory extends OverlayFactory {
  @override
  String get type => 'chat';
  
  @override
  OverlayPage create(Map<String, dynamic> params) {
    final chatHistory = params['chatHistory'] as ChatHistoryEntry?;
    final chatId = params['chatId'] as String?;
    final title = params['title'] as String?;
    
    ChatHistoryEntry history;
    
    if (chatHistory != null) {
      history = chatHistory;
    } else if (chatId != null) {
      history = ChatHistoryEntry(
        id: chatId,
        title: title ?? 'New Chat',
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
        messages: [],
      );
    } else {
      history = ChatHistoryEntry.create(title: title);
    }
    
    return ChatOverlay(chatHistory: history);
  }
}
