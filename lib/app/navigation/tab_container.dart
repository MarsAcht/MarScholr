import 'dart:async';
import 'package:app/features/chat/application/services/chat_history_service.dart';
import 'package:app/features/chat/domain/models/chat_history.dart';
import 'package:app/features/projects/application/services/project_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/features/projects/presentation/pages/project_page.dart';
import 'package:app/features/projects/presentation/pages/project_dashboard_page.dart';
import 'package:app/features/settings/presentation/pages/setting_page.dart';
import 'package:app/features/chat/presentation/pages/chat_page.dart';
import 'package:app/features/chat/presentation/pages/chat_history_page.dart';
import 'package:app/features/editor/presentation/pages/editor_page.dart';
import 'package:app/app/navigation/app_sidebar.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/core/services/event_bus.dart';

// Tab types
enum TabType { projects, chatMenu, settings, chat, project }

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

  StreamSubscription<ChatEvent>? _chatEventSubscription;
  StreamSubscription<ProjectEvent>? _projectEventSubscription;

  // Stable slot management to avoid disposing/moving tab widgets when list order changes
  final Map<String, int> _slotByTabId = {}; // tab.id -> slot index
  final List<Widget> _slotChildren = []; // stable children for IndexedStack

  @override
  void initState() {
    super.initState();
    _initializeTabs();
    _initializeEventListeners();
  }

  @override
  void dispose() {
    _chatEventSubscription?.cancel();
    _projectEventSubscription?.cancel();
    super.dispose();
  }

  void _initializeTabs() {
    _tabs = [
      AppTab(
        id: 'projects',
        title: 'Projects',
        icon: Icons.folder,
        type: TabType.projects,
        removable: false,
        content: const ProjectDashboardPage(key: ValueKey('projects-page')),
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
        content: const SizedBox.shrink(),
      ),
    ];

    // Ensure permanent tabs get stable slots
    for (final tab in _tabs) {
      _ensureSlot(tab);
    }
  }

  void _ensureSlot(AppTab tab) {
    if (_slotByTabId.containsKey(tab.id)) return;
    final slotIndex = _slotChildren.length;
    _slotByTabId[tab.id] = slotIndex;
    _slotChildren.add(KeyedSubtree(key: ValueKey(tab.id), child: tab.content));
  }

  void _initializeEventListeners() {
    _chatEventSubscription = EventBus().chatEvents.listen((event) {
      if (event is ChatTitleUpdatedEvent) {
        _handleChatTitleUpdated(event);
      }
    });

    _projectEventSubscription = EventBus().projectEvents.listen((event) {
      if (event is ProjectDeletedEvent) {
        _handleProjectDeleted(event);
      } else if (event is ProjectRenamedEvent) {
        _handleProjectRenamed(event);
      }
    });

    debugPrint('📡 TabContainer: Event listeners initialized');
  }

  void _handleChatTitleUpdated(ChatTitleUpdatedEvent event) {
    debugPrint(
      '📡 TabContainer: Received ChatTitleUpdatedEvent for ${event.chatId} -> ${event.newTitle}',
    );
    updateChatTitle(event.chatId, event.newTitle);
  }

  void _handleProjectDeleted(ProjectDeletedEvent event) {
    debugPrint(
      '📡 TabContainer: Received ProjectDeletedEvent for ${event.projectId}',
    );
    closeProjectTab(event.projectId);
  }

  void _handleProjectRenamed(ProjectRenamedEvent event) {
    debugPrint(
      '📡 TabContainer: Received ProjectRenamedEvent for ${event.oldProjectId} -> ${event.newProjectId}',
    );
    updateProjectTitle(event.oldProjectId, event.newProjectId, event.newTitle);
  }

  void openChatTab(String chatId, String chatTitle) {
    final existingIndex = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (existingIndex != -1) {
      setState(() {
        _activeTabIndex = existingIndex;
      });
      return;
    }

    final newTab = AppTab(
      id: 'chat-$chatId',
      title:
          chatTitle.length > 20
              ? '${chatTitle.substring(0, 20)}...'
              : chatTitle,
      icon: Icons.chat_bubble,
      type: TabType.chat,
      removable: true,
      content: ChatPage(
        key: ValueKey('chat-$chatId'),
        chatId: chatId,
        chatTitle: chatTitle,
      ),
      chatId: chatId,
    );

    setState(() {
      _tabs.add(newTab);
      _ensureSlot(newTab);
      _activeTabIndex = _tabs.length - 1;
    });
  }

  void openProjectTab(Project project) {
    final existingIndex = _tabs.indexWhere(
      (tab) => tab.projectId == project.id,
    );
    if (existingIndex != -1) {
      setState(() {
        _activeTabIndex = existingIndex;
      });
      return;
    }

    final newTab = AppTab(
      id: 'project-${project.id}',
      title:
          project.title.length > 20
              ? '${project.title.substring(0, 20)}...'
              : project.title,
      icon: Icons.description,
      type: TabType.project,
      removable: true,
      content: EditorPage(
        key: ValueKey('project-${project.id}'),
        project: project,
      ),
      projectId: project.id,
    );

    setState(() {
      _tabs.add(newTab);
      _ensureSlot(newTab);
      _activeTabIndex = _tabs.length - 1;
    });
  }

  void closeTab(int index) {
    if (index < 0 || index >= _tabs.length || !_tabs[index].removable) {
      return;
    }

    setState(() {
      final wasActive = _activeTabIndex == index;
      final removed = _tabs.removeAt(index);

      // If it's a removable tab with a slot, blank out its slot instead of removing child.
      final slotIdx = _slotByTabId.remove(removed.id);
      if (slotIdx != null && slotIdx >= 0 && slotIdx < _slotChildren.length) {
        _slotChildren[slotIdx] = const SizedBox.shrink();
      }

      if (_tabs.isEmpty) {
        _activeTabIndex = 0;
        return;
      }

      if (wasActive) {
        _activeTabIndex = index < _tabs.length ? index : _tabs.length - 1;
      } else if (_activeTabIndex > index) {
        _activeTabIndex--;
      }
    });
  }

  void navigateToTab(TabType type, dynamic id) async {
    // type => open a tab of that type (dashboard, chat, project, etc.)
    // id => check if exist for data tabs (project.id, chat.chatId)
    switch (type) {
      case TabType.projects:
        navigateTo(0);
      case TabType.chatMenu:
        navigateTo(1);
      case TabType.settings:
        navigateTo(2);
      case TabType.chat:
        // openChatTab(id, await chatTitleFromChatID(id));
      case TabType.project:
        // openProjectTab(projectFromId(id));
    }
  }

  void navigateTo(int index) {
    if (index >= 0 && index < _tabs.length) {
      setState(() {
        _activeTabIndex = index;
      });
    }
  }

  void updateChatTitle(String chatId, String newTitle) {
    final index = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (index != -1) {
      setState(() {
        final shortTitle =
            newTitle.length > 20 ? '${newTitle.substring(0, 20)}...' : newTitle;
        final existing = _tabs[index];
        // Preserve the existing content widget to avoid destroying in-flight state (e.g., streaming)
        _tabs[index] = AppTab(
          id: existing.id,
          title: shortTitle,
          icon: existing.icon,
          type: existing.type,
          removable: existing.removable,
          content: existing.content,
          chatId: chatId,
          projectId: existing.projectId,
        );
      });
    }
  }

  void closeChatTab(String chatId) {
    final index = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (index != -1) {
      closeTab(index);
    }
  }

  void updateProjectTitle(
    String oldProjectId,
    String newProjectId,
    String newTitle,
  ) {
    final index = _tabs.indexWhere((tab) => tab.projectId == oldProjectId);
    if (index != -1) {
      setState(() {
        final shortTitle =
            newTitle.length > 20 ? '${newTitle.substring(0, 20)}...' : newTitle;
        final existing = _tabs[index];
        // Preserve existing editor content to avoid tearing down editor state during renames
        _tabs[index] = AppTab(
          id: 'project-$newProjectId',
          title: shortTitle,
          icon: existing.icon,
          type: existing.type,
          removable: existing.removable,
          content: existing.content,
          projectId: newProjectId,
        );
      });
    }
  }

  void closeProjectTab(String projectId) {
    final index = _tabs.indexWhere((tab) => tab.projectId == projectId);
    if (index != -1) {
      closeTab(index);
    }
  }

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
          const SingleActivator(LogicalKeyboardKey.keyB, control: true):
              toggleSidebar,
          const SingleActivator(LogicalKeyboardKey.keyB, meta: true):
              toggleSidebar,
        },
        child: Focus(
          autofocus: true,
          child: Row(
            children: [
              AppSidebar(
                tabs: _tabs,
                activeIndex: _activeTabIndex,
                isCollapsed: _sidebarCollapsed,
                onToggleCollapse: toggleSidebar,
                onTabSelected: (index) {
                  if (index < _tabs.length &&
                      _tabs[index].type == TabType.settings) {
                    SettingsDialog.show(context);
                    return;
                  }

                  setState(() {
                    _activeTabIndex = index;
                  });
                },
                onTabClosed: closeTab,
              ),
              Expanded(
                child: Builder(
                  builder: (_) {
                    if (_tabs.isEmpty) {
                      return const Center(child: Text('No tabs available'));
                    }
                    final activeTab = _tabs[_activeTabIndex];
                    final slotIndex = _slotByTabId[activeTab.id] ?? 0;
                    return IndexedStack(
                      index: slotIndex,
                      children:
                          _slotChildren.isEmpty
                              ? [const SizedBox.shrink()]
                              : _slotChildren,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> chatTitleFromChatID(id) async {
    ChatHistoryEntry? entry = await ChatHistoryService.loadChatHistory(id);
    return entry?.title;
  }

  Future<Project?> projectFromId(id) {
    ProjectService projectService = new ProjectService();
    return projectService.getProjectById(id);
  }
}
