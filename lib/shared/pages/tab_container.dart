import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home_page.dart';
import '../../project_page/pages/project_page.dart';
import '../../setting_page/setting_page.dart';
import '../../chat_page/pages/chat_page.dart';
import '../../chat_page/pages/chat_history_page.dart';
import '../../editor_page/pages/editor_page.dart';
import '../widgets/app_sidebar.dart';
import '../../project_page/models/project.dart';
import '../services/event_bus.dart';

// Tab types
enum TabType { home, projects, chatMenu, settings, chat, project }

class AppTab {
  final String id;
  final String title;
  final IconData icon;
  final TabType type;
  final bool removable;
  final Widget content;
  final String? chatId;
  final String? projectId;

  AppTab({
    required this.id,
    required this.title,
    required this.icon,
    required this.type,
    required this.removable,
    required this.content,
    this.chatId,
    this.projectId,
  });
}

class TabContainer extends StatefulWidget {
  const TabContainer({super.key});

  static TabContainerState? of(BuildContext context) {
    return context.findAncestorStateOfType<TabContainerState>();
  }

  @override
  State<TabContainer> createState() => TabContainerState();
}

class TabContainerState extends State<TabContainer> {
  List<AppTab> _tabs = [];
  int _activeTabIndex = 0;
  bool _sidebarCollapsed = false;
  
  // Event subscriptions for listening to events
  StreamSubscription<ChatEvent>? _chatEventSubscription;
  StreamSubscription<ProjectEvent>? _projectEventSubscription;

  @override
  void initState() {
    super.initState();
    _initializeTabs();
    _initializeEventListeners();
  }
  
  @override
  void dispose() {
    // Clean up event subscriptions
    _chatEventSubscription?.cancel();
    _projectEventSubscription?.cancel();
    super.dispose();
  }

  void _initializeTabs() {
    _tabs = [
      AppTab(
        id: 'home',
        title: 'Home',
        icon: Icons.home,
        type: TabType.home,
        removable: false,
        content: const HomePage(key: ValueKey('home-page')),
      ),
      AppTab(
        id: 'projects',
        title: 'Projects',
        icon: Icons.folder,
        type: TabType.projects,
        removable: false,
        content: const ProjectPage(key: ValueKey('projects-page')),
      ),
      AppTab(
        id: 'chat-menu',
        title: 'Chat',
        icon: Icons.chat,
        type: TabType.chatMenu,
        removable: false,
        content: const ChatHistoryPage(key: ValueKey('chat-menu-page')),
      ),
      AppTab(
        id: 'settings',
        title: 'Settings',
        icon: Icons.settings,
        type: TabType.settings,
        removable: false,
        content: const SizedBox.shrink(), // Empty content since dialog will be shown
      ),
    ];
  }
  
  /// Initialize event listeners for chat and project events
  void _initializeEventListeners() {
    // Listen to chat events (for chat title updates)
    _chatEventSubscription = EventBus().chatEvents.listen((event) {
      if (event is ChatTitleUpdatedEvent) {
        _handleChatTitleUpdated(event);
      }
    });
    
    // Listen to project events (for project deletion)
    _projectEventSubscription = EventBus().projectEvents.listen((event) {
      if (event is ProjectDeletedEvent) {
        _handleProjectDeleted(event);
      } else if (event is ProjectRenamedEvent) {
        _handleProjectRenamed(event);
      }
    });
    
    debugPrint('📡 TabContainer: Event listeners initialized');
  }
  
  /// Handle chat title updated event
  void _handleChatTitleUpdated(ChatTitleUpdatedEvent event) {
    debugPrint('📡 TabContainer: Received ChatTitleUpdatedEvent for ${event.chatId} -> ${event.newTitle}');
    updateChatTitle(event.chatId, event.newTitle);
  }
  
  /// Handle project deleted event
  void _handleProjectDeleted(ProjectDeletedEvent event) {
    debugPrint('📡 TabContainer: Received ProjectDeletedEvent for ${event.projectId}');
    closeProjectTab(event.projectId);
  }
  
  /// Handle project renamed event
  void _handleProjectRenamed(ProjectRenamedEvent event) {
    debugPrint('📡 TabContainer: Received ProjectRenamedEvent for ${event.oldProjectId} -> ${event.newProjectId}');
    updateProjectTitle(event.oldProjectId, event.newProjectId, event.newTitle);
  }

  // Open a new chat tab
  void openChatTab(String chatId, String chatTitle) {
    // Check if chat tab already exists
    final existingIndex = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (existingIndex != -1) {
      setState(() {
        _activeTabIndex = existingIndex;
      });
      return;
    }

    // Create new chat tab with unique key to maintain state
    final newTab = AppTab(
      id: 'chat-$chatId',
      title: chatTitle.length > 20 ? '${chatTitle.substring(0, 20)}...' : chatTitle,
      icon: Icons.chat_bubble,
      type: TabType.chat,
      removable: true,
      content: ChatPage(
        key: ValueKey('chat-$chatId'), // Unique key to maintain state
        chatId: chatId, 
        chatTitle: chatTitle,
      ),
      chatId: chatId,
    );

    setState(() {
      _tabs.add(newTab);
      _activeTabIndex = _tabs.length - 1;
    });
  }

  // Open a new project tab
  void openProjectTab(Project project) {
    // Check if project tab already exists
    final existingIndex = _tabs.indexWhere((tab) => tab.projectId == project.id);
    if (existingIndex != -1) {
      setState(() {
        _activeTabIndex = existingIndex;
      });
      return;
    }

    // Create new project tab with unique key to maintain state
    final newTab = AppTab(
      id: 'project-${project.id}',
      title: project.title.length > 20 ? '${project.title.substring(0, 20)}...' : project.title,
      icon: Icons.description,
      type: TabType.project,
      removable: true,
      content: EditorPage(
        key: ValueKey('project-${project.id}'), // Unique key to maintain state
        project: project,
      ),
      projectId: project.id,
    );

    setState(() {
      _tabs.add(newTab);
      _activeTabIndex = _tabs.length - 1;
    });
  }

  // Close a tab
  void closeTab(int index) {
    if (index < 0 || index >= _tabs.length || !_tabs[index].removable) {
      return;
    }

    setState(() {
      _tabs.removeAt(index);
      if (_activeTabIndex >= _tabs.length) {
        // Navigate to Home tab (index 0) instead of last tab
        _activeTabIndex = 0;
      } else if (_activeTabIndex >= index && _activeTabIndex > 0) {
        _activeTabIndex--;
      } else if (_activeTabIndex == index) {
        // If we're closing the currently active tab, go to Home tab
        _activeTabIndex = 0;
      }
    });
  }

  // Navigate to specific tab
  void navigateTo(int index) {
    if (index >= 0 && index < _tabs.length) {
      setState(() {
        _activeTabIndex = index;
      });
    }
  }

  // Update chat title
  void updateChatTitle(String chatId, String newTitle) {
    final index = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (index != -1) {
      setState(() {
        final shortTitle = newTitle.length > 20 ? '${newTitle.substring(0, 20)}...' : newTitle;
        _tabs[index] = AppTab(
          id: _tabs[index].id,
          title: shortTitle,
          icon: _tabs[index].icon,
          type: _tabs[index].type,
          removable: _tabs[index].removable,
          content: ChatPage(
            key: ValueKey('chat-$chatId'), // Preserve state with same key
            chatId: chatId, 
            chatTitle: newTitle,
          ),
          chatId: chatId,
        );
      });
    }
  }

  // Close chat tab by chatId
  void closeChatTab(String chatId) {
    final index = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (index != -1) {
      closeTab(index);
    }
  }

  // Update project title and ID
  void updateProjectTitle(String oldProjectId, String newProjectId, String newTitle) {
    final index = _tabs.indexWhere((tab) => tab.projectId == oldProjectId);
    if (index != -1) {
      setState(() {
        final shortTitle = newTitle.length > 20 ? '${newTitle.substring(0, 20)}...' : newTitle;
        // Create a new project object with updated id and title
        final updatedProject = Project(
          id: newProjectId,
          title: newTitle,
          createdAt: DateTime.now(), // These will be updated when the project is reloaded
          lastModified: DateTime.now(),
          documents: [], // Will be reloaded
        );
        
        _tabs[index] = AppTab(
          id: 'project-$newProjectId',
          title: shortTitle,
          icon: _tabs[index].icon,
          type: _tabs[index].type,
          removable: _tabs[index].removable,
          content: EditorPage(
            key: ValueKey('project-$newProjectId'), // New key with updated ID
            project: updatedProject,
          ),
          projectId: newProjectId,
        );
      });
    }
  }

  // Close project tab by projectId
  void closeProjectTab(String projectId) {
    final index = _tabs.indexWhere((tab) => tab.projectId == projectId);
    if (index != -1) {
      closeTab(index);
    }
  }

  // Toggle sidebar collapsed state
  void toggleSidebar() {
    setState(() {
      _sidebarCollapsed = !_sidebarCollapsed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyB, control: true): toggleSidebar,
          const SingleActivator(LogicalKeyboardKey.keyB, meta: true): toggleSidebar,
        },
        child: Focus(
          autofocus: true,
          child: Row(
            children: [
              // Left Sidebar
              AppSidebar(
                tabs: _tabs,
                activeIndex: _activeTabIndex,
                isCollapsed: _sidebarCollapsed,
                onToggleCollapse: toggleSidebar,
                onTabSelected: (index) {
                  // Handle settings tab specially - show dialog instead of switching tab
                  if (index < _tabs.length && _tabs[index].type == TabType.settings) {
                    SettingsDialog.show(context);
                    return;
                  }
                  
                  setState(() {
                    _activeTabIndex = index;
                  });
                },
                onTabClosed: closeTab,
              ),
              // Main content area
              Expanded(
                child: IndexedStack(
                  index: _activeTabIndex < _tabs.length ? _activeTabIndex : 0,
                  children: _tabs.isNotEmpty 
                      ? _tabs.map((tab) => tab.content).toList()
                      : [const Center(child: Text('No tabs available'))],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}