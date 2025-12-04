import 'dart:async';
import 'package:flutter/material.dart';
import 'package:app/features/chat/presentation/widgets/chat_widget.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/core/services/event_bus.dart';
import 'package:app/features/chat/application/session/chat_session_manager.dart';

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
      final modelName =
          settings.siliconflowModel.isEmpty
              ? 'No Model'
              : settings.siliconflowModel;

      setState(() {
        _currentModel = modelName;
      });

      // Update chat widget model if available
      if (_chatKey.currentState != null &&
          settings.siliconflowModel.isNotEmpty) {
        _chatKey.currentState?.updateModelName(settings.siliconflowModel);
      }
    } catch (e) {
      debugPrint('Error loading model info: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return
    _buildChatWidget();
    // Scaffold(body: _buildChatWidget());
  }

  Widget _buildChatWidget() {
    return FutureBuilder(
      future: ChatSessionManager.instance.getOrCreate(widget.chatId ?? ''),
      builder: (context, snapshot) {
        // We still render the widget; ChatWidget will lazily bind to the session when available
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: ChatWidget(
            key: _chatKey,
            useApiService: true,
            chatId: widget.chatId,
            modelName: _currentModel,
          ),
        );
      },
    );
  }
}
