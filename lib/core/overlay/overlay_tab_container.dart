import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'overlay_manager.dart';
import 'overlay_page.dart';
import 'implementations/permanent_overlays.dart';
import 'implementations/dynamic_overlays.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/chat/domain/models/chat_history.dart';
import 'package:app/app/navigation/app_sidebar.dart';
import 'package:app/app/navigation/tab_container.dart'; // Import existing AppTab and TabType

/// Integration layer that bridges the new overlay system with existing UI
/// Provides backward compatibility while transitioning to the overlay architecture
class OverlayTabContainer extends StatefulWidget {
  const OverlayTabContainer({super.key});

  static OverlayTabContainerState? of(BuildContext context) {
    return context.findAncestorStateOfType<OverlayTabContainerState>();
  }

  @override
  State<OverlayTabContainer> createState() => OverlayTabContainerState();
}

class OverlayTabContainerState extends State<OverlayTabContainer> {
  late OverlayManager _overlayManager;

  @override
  void initState() {
    super.initState();
    _initializeOverlaySystem();
  }

  void _initializeOverlaySystem() {
    _overlayManager = OverlayManager();
    
    // Register overlay factories
    _overlayManager.registerFactory('home', StaticOverlayFactory('home', homeOverlay));
    _overlayManager.registerFactory('projects', StaticOverlayFactory('projects', projectsOverlay));
    _overlayManager.registerFactory('chat-menu', StaticOverlayFactory('chat-menu', chatMenuOverlay));
    _overlayManager.registerFactory('settings', StaticOverlayFactory('settings', settingsOverlay));
    _overlayManager.registerFactory('project', ProjectOverlayFactory());
    _overlayManager.registerFactory('chat', ChatOverlayFactory());
    
    // Initialize with permanent overlays
    _overlayManager.initializePermanentOverlays([
      homeOverlay,
      projectsOverlay,
      chatMenuOverlay,
    ]);
  }

  @override
  void dispose() {
    _overlayManager.dispose();
    super.dispose();
  }

  /// Open a project tab (backward compatibility method)
  void openProjectTab(Project project) {
    _overlayManager.openOverlay('project', {
      'project': project,
      'projectId': project.id,
    });
  }

  /// Open a chat tab (backward compatibility method)
  void openChatTab({String? chatId, String? title, ChatHistoryEntry? chatHistory}) {
    _overlayManager.openOverlay('chat', {
      'chatId': chatId,
      'title': title,
      'chatHistory': chatHistory,
    });
  }

  /// Close a tab by type and ID (backward compatibility method)
  void closeTab(String type, String id) {
    if (type == 'project') {
      _overlayManager.closeOverlayById('project_$id');
    } else if (type == 'chat') {
      _overlayManager.closeOverlayById('chat_$id');
    }
  }

  /// Close all removable tabs (backward compatibility method)
  void closeAllTabs() {
    _overlayManager.closeAllRemovableOverlays();
  }

  /// Activate a tab (backward compatibility method)
  void activateTab(String overlayId) {
    _overlayManager.activateOverlayById(overlayId);
  }

  /// Update chat title (backward compatibility method)
  void updateChatTitle(String chatId, String newTitle) {
    _overlayManager.updateOverlay('chat_$chatId', {'title': newTitle});
  }

  /// Convert OverlayPage to legacy AppTab format for VSCodeTabBar
  List<AppTab> _convertOverlaysToTabs() {
    return _overlayManager.overlays.map((overlay) {
      return AppTab(
        id: overlay.id,
        title: overlay.title,
        icon: _getIconData(overlay.icon),
        type: _getTabType(overlay),
        removable: overlay.removable,
        content: overlay.buildContent(context),
      );
    }).toList();
  }

  /// Extract IconData from Widget icon
  IconData _getIconData(Widget iconWidget) {
    if (iconWidget is Icon && iconWidget.icon != null) {
      return iconWidget.icon!;
    }
    return Icons.tab; // Default fallback
  }

  /// Convert overlay to legacy TabType
  TabType _getTabType(OverlayPage overlay) {
    switch (overlay.id) {
      case 'home':
        return TabType.home;
      case 'projects':
        return TabType.projects;
      case 'chat-menu':
        return TabType.chatMenu;
      case 'settings':
        return TabType.settings;
      default:
        if (overlay.id.startsWith('project_')) {
          return TabType.project;
        } else if (overlay.id.startsWith('chat_')) {
          return TabType.chat;
        }
        return TabType.home; // Fallback
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OverlayManager>.value(
      value: _overlayManager,
      child: Consumer<OverlayManager>(
        builder: (context, overlayManager, child) {
          final tabs = _convertOverlaysToTabs();
          
          return Scaffold(
            body: Row(
              children: [
                // Sidebar
                AppSidebar(
                  tabs: tabs,
                  activeIndex: overlayManager.activeIndex,
                  isCollapsed: false, // Default to expanded for overlay system
                  onToggleCollapse: () {}, // No collapse functionality in overlay system
                  onTabSelected: (index) {
                    overlayManager.activateOverlay(index);
                  },
                  onTabClosed: (index) {
                    overlayManager.closeOverlay(index);
                  },
                ),
                
                // Content area with IndexedStack for state preservation
                Expanded(
                  child: IndexedStack(
                    index: overlayManager.activeIndex,
                    children: overlayManager.overlays.map((overlay) {
                      return Container(
                        key: ValueKey(overlay.getStateKey()),
                        child: overlay.buildContent(context),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Re-export existing classes for convenience
/// AppTab and TabType are imported from tab_container.dart
