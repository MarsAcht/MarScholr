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

  // Handle settings events
  void _handleSettingsEvent(SettingsEvent event) {
    if (event is SettingsUpdatedEvent && event.modelName != null) {
      debugPrint(
        'ChatPage received settings update with model: ${event.modelName}',
      );
      // Just reload model info to update UI and chat widget
      _loadModelInfo();
    }
  }

  // Load model information from settings
  Future<void> _loadModelInfo() async {
    try {
      final settings = await UserSettingsService.loadSettings();
      String modelName =
          settings.siliconflowModel.isNotEmpty
              ? settings.siliconflowModel
              : 'No Model';

      setState(() {
        _currentModel = modelName;
      });

      // If chat widget is already initialized, update its model
      if (_chatKey.currentState != null &&
          settings.siliconflowModel.isNotEmpty) {
        // Force the ChatWidget to reinitialize its chat service with the new model
        _chatKey.currentState?.updateModelName(settings.siliconflowModel);
      }

      debugPrint('Model information updated: $_currentModel');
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

  // Handle chat message from the ChatWidget
  // This is only used as a fallback when API service is disabled
  void _handleChatMessage(String message) {
    // When API service is enabled in ChatWidget, this callback won't be used
    // as the widget will handle the API communication directly
    _chatKey.currentState?.setTyping(true);

    // Simulate AI response after a delay
    Future.delayed(const Duration(seconds: 1), () {
      _chatKey.currentState?.addAssistantMessage(
        'I received your message: "$message". This is a simulated response from the AI assistant.',
      );
      _chatKey.currentState?.setTyping(false);
    });
  }

  Widget _buildBody() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      // Use LayoutBuilder to get the available size
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            height: constraints.maxHeight, // Take full available height
            child: ChatWidget(
              key: _chatKey,
              useApiService: true,
              onSendMessage: _handleChatMessage,
              chatId:
                  widget.chatId, // Pass the chat ID for history loading/saving
              modelName:
                  _currentModel, // Pass the current model name to the ChatWidget
            ),
          );
        },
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
