import 'package:flutter/material.dart';
import '../overlay_page.dart';
import 'package:app/app/home/home_page.dart';
import 'package:app/features/projects/presentation/pages/project_page.dart';
import 'package:app/features/chat/presentation/pages/chat_history_page.dart';

/// Generic static overlay for permanent tabs (non-removable pages)
class StaticOverlay extends OverlayPage {
  final String _id;
  final String _title;
  final IconData _icon;
  final int _priority;
  final Widget Function(BuildContext) _builder;
  
  StaticOverlay({
    required String id,
    required String title,
    required IconData icon,
    required int priority,
    required Widget Function(BuildContext) builder,
  }) : _id = id,
       _title = title,
       _icon = icon,
       _priority = priority,
       _builder = builder;
  
  @override
  String get id => _id;
  
  @override
  String get title => _title;
  
  @override
  Widget get icon => Icon(_icon);
  
  @override
  bool get removable => false;
  
  @override
  int get priority => _priority;
  
  @override
  Widget buildContent(BuildContext context) => _builder(context);
  
  @override
  String getStateKey() => '$_id-state';
  
  @override
  bool matches(Map<String, dynamic> params) => false; // Static overlays are unique
}

/// Factory for creating static overlays
class StaticOverlayFactory extends OverlayFactory {
  final String _type;
  final StaticOverlay _overlay;
  
  StaticOverlayFactory(this._type, this._overlay);
  
  @override
  String get type => _type;
  
  @override
  OverlayPage create(Map<String, dynamic> params) => _overlay;
}

/// Predefined static overlays
final homeOverlay = StaticOverlay(
  id: 'home',
  title: 'Home', 
  icon: Icons.home,
  priority: 0,
  builder: (context) => const HomePage(key: ValueKey('home-page')),
);

final projectsOverlay = StaticOverlay(
  id: 'projects',
  title: 'Projects',
  icon: Icons.folder, 
  priority: 1,
  builder: (context) => const ProjectPage(key: ValueKey('projects-page')),
);

final chatMenuOverlay = StaticOverlay(
  id: 'chat-menu',
  title: 'Chat',
  icon: Icons.chat,
  priority: 2, 
  builder: (context) => const ChatHistoryPage(key: ValueKey('chat-history-page')),
);

final settingsOverlay = StaticOverlay(
  id: 'settings',
  title: 'Settings',
  icon: Icons.settings,
  priority: 99,
  builder: (context) => const SizedBox.shrink(), // Empty content since dialog will be shown
);
