import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/chat_widget.dart';
import '../main_scaffold.dart';
import '../models/user_settings.dart';
import '../services/event_bus.dart';

class ChatPage extends StatefulWidget {
  final String? chatId;
  final String? chatTitle;

  const ChatPage({super.key, this.chatId, this.chatTitle});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  // Chat widget reference
  final GlobalKey<ChatWidgetState> _chatKey = GlobalKey<ChatWidgetState>();

  // Current model name for the indicator
  String _currentModel = 'No Model';

  // StreamSubscription for settings events
  StreamSubscription<SettingsEvent>? _settingsSubscription;

  @override
  void initState() {
    super.initState();
    _loadModelInfo();

    // Listen for settings changes
    _settingsSubscription = EventBus().settingsEvents.listen(
      _handleSettingsEvent,
    );
  }

  @override
  void dispose() {
    // Cancel subscription
    _settingsSubscription?.cancel();
    super.dispose();
  }

  void _handleSettingsEvent(SettingsEvent event) {
    if (event is SettingsUpdatedEvent && event.modelName != null) {
      _loadModelInfo();
    }
  }

  Future<void> _loadModelInfo() async {
    try {
      final settings = await UserSettingsService.loadSettings();
      final modelName = settings.siliconflowModel.isEmpty 
          ? 'No Model' 
          : settings.siliconflowModel;

      setState(() {
        _currentModel = modelName;
      });

      // Update chat widget model if available
      if (_chatKey.currentState != null && settings.siliconflowModel.isNotEmpty) {
        _chatKey.currentState?.updateModelName(settings.siliconflowModel);
      }
    } catch (e) {
      debugPrint('Error loading model info: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surface,
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _buildAppBar(context),
        body: _buildBody(),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
      elevation: 0,
      title: Text(
        widget.chatTitle ?? 'Chat',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 18,
        ),
      ),
      automaticallyImplyLeading: false,
      leading: _buildSidebarToggle(context),
      actions: [
        // Model indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.model_training,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                _currentModel,
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }


  Widget _buildBody() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: ChatWidget(
        key: _chatKey,
        useApiService: true,
        chatId: widget.chatId,
        modelName: _currentModel,
      ),
    );
  }

  // Build the sidebar toggle button
  Widget? _buildSidebarToggle(BuildContext context) {
    final scaffoldState = MainScaffold.of(context);
    if (scaffoldState == null) return null;

    return ValueListenableBuilder<bool>(
      valueListenable: scaffoldState.sidebarVisibleNotifier,
      builder: (context, isVisible, _) {
        return IconButton(
          icon: Icon(isVisible ? Icons.menu_open : Icons.menu),
          onPressed: scaffoldState.toggleSidebar,
          tooltip: isVisible ? 'Hide sidebar' : 'Show sidebar',
        );
      },
    );
  }
}
