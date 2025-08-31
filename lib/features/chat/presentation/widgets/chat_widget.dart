import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:app/features/chat/application/services/chat_service.dart';
import 'package:app/features/chat/application/services/chat_history_service.dart';
import 'package:app/core/services/event_bus.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/app/app_state.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

/// Model class for chat messages
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String id; // Unique identifier for each message

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    String? id,
  }) : timestamp = timestamp ?? DateTime.now(),
       id =
           id ??
           '${DateTime.now().microsecondsSinceEpoch}_${DateTime.now().hashCode}';
}

/// A widget for displaying and interacting with a chat interface
class ChatWidget extends StatefulWidget {
  final Function(String)? onSendMessage;
  final List<ChatMessage>? initialMessages;
  final bool useApiService;
  final String? chatId; // Chat ID for saving/loading history
  final String? modelName; // Model name to use for this chat

  const ChatWidget({
    super.key,
    this.onSendMessage,
    this.initialMessages,
    this.useApiService = false,
    this.chatId,
    this.modelName,
  });

  @override
  ChatWidgetState createState() => ChatWidgetState();
}

class ChatWidgetState extends State<ChatWidget> {
  // Controller for the chat input field
  final TextEditingController _messageController = TextEditingController();
  // Scroll controller for auto-scrolling
  final ScrollController _scrollController = ScrollController();
  late List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _isStreaming = false;

  // Last save timestamp to avoid too frequent saves
  DateTime? _lastSave;

  // Stream/Subscription for streaming responses
  Stream<String>? _currentStream;
  StreamSubscription<String>? _streamSubscription;
  bool _shouldCancelStream = false;

  // Chat service for API communication
  ChatService? _chatService;
  bool _isApiKeyMissing = false;
  String? _errorMessage;

  // Chat history ID
  String? _chatId;

  // Current model name
  String? _currentModelName;

  // (legacy hover state removed; no longer used)

  void _insertNewlineAtCursor() {
    final selection = _messageController.selection;
    final fullText = _messageController.text;
    final start = selection.start.clamp(0, fullText.length);
    final end = selection.end.clamp(0, fullText.length);
    final newText = fullText.replaceRange(start, end, '\n');
    _messageController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + 1),
    );
  }

  // Inline edit state for user messages (ChatGPT-like)
  String? _editingMessageId;
  TextEditingController? _editController;

  @override
  void initState() {
    super.initState();
    _chatId = widget.chatId;
    _currentModelName = widget.modelName;

    // Initialize messages list from initial messages or empty list
    _messages = widget.initialMessages?.toList() ?? [];
    debugPrint(
      'ChatWidget initialized with chatId: $_chatId, initial messages count: ${_messages.length}',
    );

    // If we have a chat ID, load messages from history
    if (_chatId != null && _chatId!.isNotEmpty) {
      _loadChatHistory();
    }

    // Initialize chat service if enabled
    if (widget.useApiService) {
      _refreshChatServiceWithLatestSettings();
    }

    // ALWAYS listen for settings changes through EventBus regardless of useApiService
    // This ensures synchronization across all pages
    EventBus().settingsEvents.listen((event) {
      if (event is SettingsUpdatedEvent && mounted) {
        debugPrint('ChatWidget received settings update event');

        // If API key or model was updated, force refresh
        if (event.siliconflowApiKey != null ||
            (event.modelName != null && widget.useApiService)) {
          _refreshChatServiceWithLatestSettings();
        }
      }
    });

    // Add a post-frame callback to initialize API key from app state after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.useApiService && mounted) {
        try {
          // Try to get API key from app state
          final appState = Provider.of<AppState>(context, listen: false);
          if (appState.siliconflowApiKey != null &&
              appState.siliconflowApiKey!.isNotEmpty) {
            setApiKey(appState.siliconflowApiKey!);
          }
        } catch (e) {
          debugPrint('Error accessing AppState: $e');
        }
      }
    });
  }

  /// Update the chat service with the current messages from the widget
  void _updateChatServiceWithMessages() {
    if (_chatService == null) return;

    // Clear existing messages in the service
    _chatService!.clearConversation();

    // Add each message to the service in the correct order
    for (final message in _messages) {
      if (message.isUser) {
        _chatService!.addUserMessage(message.text);
      } else {
        _chatService!.addAssistantMessage(message.text);
      }
    }

    debugPrint(
      'Updated chat service with ${_messages.length} messages from chat history',
    );
  }

  @override
  void didUpdateWidget(ChatWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // If the chatId changed, load the new chat history
    if (widget.chatId != oldWidget.chatId) {
      debugPrint(
        'ChatWidget chatId changed from ${oldWidget.chatId} to ${widget.chatId}',
      );
      _chatId = widget.chatId;

      // Clear messages before loading new chat history
      setState(() {
        _messages = [];
      });

      _loadChatHistory();
    }
  }

  @override
  void dispose() {
    // Cancel any in-flight streaming to avoid leaked connections
    if (_isStreaming) {
      _cancelStreaming();
    }
    _streamSubscription?.cancel();
    _streamSubscription = null;
    _editController?.dispose();
    // Save chat history before disposing
    if (_messages.isNotEmpty && _chatId != null && _chatId!.isNotEmpty) {
      debugPrint(
        'Saving chat history before dispose: ${_messages.length} messages for chat $_chatId',
      );
      _forceSaveChatHistory();
    }
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Scroll to the bottom of the chat
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 10),
          curve: Curves.easeOut,
        );
      });
    }
  }

  /// Add a user message to the chat
  void addUserMessage(String message) {
    if (message.trim().isEmpty) return;

    if (!mounted) return;
    setState(() {
      _messages.add(ChatMessage(text: message, isUser: true));
    });

    debugPrint('Added user message, now have ${_messages.length} messages');
    // Scroll to bottom after adding message
    _scrollToBottom();
    // Save chat history if we have a chat ID
    _saveChatHistory();
  }

  /// Add or update the last assistant message (handles both new messages and streaming updates)
  void addOrUpdateAssistantMessage(String content, {bool isStreaming = false}) {
    if (!mounted) return;
    setState(() {
      if (isStreaming && _messages.isNotEmpty && !_messages.last.isUser) {
        // Update existing assistant message for streaming
        final lastMessage = _messages.last;
        _messages[_messages.length - 1] = ChatMessage(
          text: content,
          isUser: false,
          timestamp: lastMessage.timestamp,
          id: lastMessage.id,
        );
      } else {
        // Add new assistant message
        _messages.add(ChatMessage(text: content, isUser: false));
      }
    });

    // Auto-scroll during streaming updates for better UX
    if (mounted) _scrollToBottom();

    if (!isStreaming && mounted) {
      debugPrint(
        'Added assistant message, now have ${_messages.length} messages',
      );
      _saveChatHistory();
    }
  }

  /// Set the typing indicator visibility
  void setTyping(bool isTyping) {
    if (!mounted) return;
    setState(() {
      _isTyping = isTyping;
    });
  }

  // Set API key programmatically
  Future<void> setApiKey(String apiKey) async {
    debugPrint('Setting new API key in settings');

    try {
      // Update settings
      final settings = await UserSettingsService.loadSettings();
      final updatedSettings = settings.copyWith(siliconflowApiKey: apiKey);
      await UserSettingsService.saveSettings(updatedSettings);

      // Create a new chat service and update state
      _chatService = ChatService(settings: updatedSettings);
      _isApiKeyMissing = apiKey.isEmpty;

      // Update UI state
      setState(() {
        _errorMessage = null;
      });

      // Update chat service with current messages if we have a valid API key
      if (!_isApiKeyMissing && _messages.isNotEmpty) {
        _updateChatServiceWithMessages();
      }

      // Update app state if available
      if (mounted) {
        try {
          final appState = Provider.of<AppState>(context, listen: false);
          appState.setSiliconflowApiKey(apiKey);
        } catch (e) {
          debugPrint('Error updating AppState: $e');
        }
      }

      // Notify all other widgets about the API key change
      EventBus().fireSettingsEvent(
        SettingsUpdatedEvent(siliconflowApiKey: apiKey),
      );

      debugPrint('API key updated and event fired to synchronize all pages');
    } catch (e) {
      debugPrint('Error updating settings: $e');
    }
  }

  /// Load chat history from storage
  Future<void> _loadChatHistory() async {
    if (_chatId == null || _chatId!.isEmpty) return;

    debugPrint('Loading chat history for $_chatId');
    try {
      final chatHistory = await ChatHistoryService.loadChatHistory(_chatId!);
      if (chatHistory != null) {
        debugPrint(
          'Loaded chat history with ${chatHistory.messages.length} messages',
        );
        setState(() {
          _messages = chatHistory.messages;
        });

        // Auto-scroll to bottom when chat history is loaded
        if (_messages.isNotEmpty) {
          _scrollToBottom();
        }

        // If using API service, update the chat service with the loaded messages
        if (_chatService != null) {
          _updateChatServiceWithMessages();
        }

        // If loaded an empty history but we have initial messages, use those and save them
        if (_messages.isEmpty &&
            widget.initialMessages != null &&
            widget.initialMessages!.isNotEmpty) {
          setState(() {
            _messages = widget.initialMessages!;
          });
          _forceSaveChatHistory();
        }
      } else {
        debugPrint(
          'No chat history found, using initial messages if available',
        );
        if (widget.initialMessages != null) {
          setState(() {
            _messages = widget.initialMessages!;
          });
          // Save initial messages to create the history
          if (_messages.isNotEmpty) {
            _forceSaveChatHistory();
          }
        } else {
          // Create an empty chat history
          debugPrint('Creating new empty chat history for $_chatId');
          await ChatHistoryService.updateChatWithMessages(_chatId!, []);
        }
      }
    } catch (e) {
      debugPrint('Error loading chat history: $e');
      // Fall back to initial messages if provided
      if (widget.initialMessages != null) {
        setState(() {
          _messages = widget.initialMessages!;
        });
        _forceSaveChatHistory();
      }
    }
  }

  /// Save chat history to storage with rate limiting
  Future<void> _saveChatHistory() async {
    if (_chatId == null || _chatId!.isEmpty) return;

    // Rate limit saves to at most once per second
    final now = DateTime.now();
    if (_lastSave != null && now.difference(_lastSave!).inMilliseconds < 1000) {
      debugPrint('Skipping save due to rate limiting, will save later');
      // Schedule a save for later
      Future.delayed(Duration(milliseconds: 1200), _forceSaveChatHistory);
      return;
    }

    await _forceSaveChatHistory();
  }

  /// Force save chat history regardless of rate limiting
  Future<void> _forceSaveChatHistory() async {
    if (_chatId == null || _chatId!.isEmpty) return;

    _lastSave = DateTime.now();
    debugPrint(
      'Saving chat history: ${_messages.length} messages for chat $_chatId',
    );

    // Save and wait for completion
    try {
      final result = await ChatHistoryService.updateChatWithMessages(
        _chatId!,
        _messages,
      );
      debugPrint(
        'Saved chat history successfully. Chat history now has ${result.messages.length} messages',
      );

      // Fire an event to notify listeners (like the sidebar) that a chat has been updated
      EventBus().fireChatEvent(
        ChatUpdatedEvent(chatId: _chatId!, messageCount: _messages.length),
      );
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }

  // Update the chat service with the latest settings before sending a message
  Future<void> _refreshChatServiceWithLatestSettings() async {
    try {
      // Load the latest settings
      final settings = await UserSettingsService.loadSettings();

      // Create a new chat service instance
      _chatService = ChatService(settings: settings);

      // Update the API key missing flag
      final apiKey = settings.siliconflowApiKey ?? "";
      _isApiKeyMissing = apiKey.isEmpty;

      // Update model name if needed
      if (settings.siliconflowModel.isNotEmpty &&
          settings.siliconflowModel != _currentModelName &&
          settings.siliconflowModel != 'No Model') {
        _currentModelName = settings.siliconflowModel;
      }

      debugPrint(
        'Chat service refreshed with latest settings. API key status: ${_isApiKeyMissing ? "missing" : "present"}',
      );

      // Update chat service with messages if API key is valid
      if (!_isApiKeyMissing && _messages.isNotEmpty) {
        _updateChatServiceWithMessages();
      }
    } catch (e) {
      debugPrint('Error refreshing chat service settings: $e');
      _isApiKeyMissing = true;
    }
  }

  /// Handle streaming response from the API
  Future<void> _handleStreamingResponse(String userMessage) async {
    String accumulatedContent = '';
    _shouldCancelStream = false;
    if (!mounted) return;
    setState(() {
      _isStreaming = true;
    });

    try {
      _currentStream = _chatService!.sendMessageStream(userMessage);
      _streamSubscription = _currentStream!.listen(
        (chunk) {
          if (_shouldCancelStream || !mounted) return;
          accumulatedContent += chunk;
          final trimmedContent = accumulatedContent.trimLeft();
          addOrUpdateAssistantMessage(trimmedContent, isStreaming: true);
        },
        onError: (e) {
          if (_shouldCancelStream || !mounted) return;
          setState(() {
            _errorMessage = 'Streaming error: ${e.toString()}';
          });
        },
        onDone: () {
          if (!mounted) return;
          setState(() {
            _isStreaming = false;
          });
          _currentStream = null;
          _streamSubscription = null;
          if (!_shouldCancelStream) {
            _saveChatHistory();
          }
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (!_shouldCancelStream && mounted) {
        setState(() {
          _errorMessage = 'Streaming error: ${e.toString()}';
          _isStreaming = false;
        });
      }
      _currentStream = null;
      _streamSubscription = null;
    }
  }

  /// Cancel the current streaming response
  void _cancelStreaming() {
    _shouldCancelStream = true;
    _streamSubscription?.cancel();
    _streamSubscription = null;
    if (mounted) {
      setState(() {
        _isStreaming = false;
        _isTyping = false;
      });
    }
    _currentStream = null;
  }

  /// Handle sending a message or stopping current stream
  void _handleSendMessage() async {
    // If currently streaming, cancel it
    if (_isStreaming) {
      _cancelStreaming();
      return;
    }

    final userMessage = _messageController.text.trim();
    if (userMessage.isEmpty) return;

    _messageController.clear();

    // Add user message to UI
    addUserMessage(userMessage);
    setTyping(true);
    if (mounted) {
      setState(() {
        _errorMessage = null;
      });
    }

    try {
      // Refresh the chat service with latest settings if using API
      if (widget.useApiService) {
        await _refreshChatServiceWithLatestSettings();

        // Check if API key is missing
        if (_isApiKeyMissing) {
          throw Exception('API key is required');
        }

        // Send the message using API service with streaming
        if (_chatService != null) {
          await _handleStreamingResponse(userMessage);
        }
      }
      // Handle external message handler if provided
      else if (widget.onSendMessage != null) {
        widget.onSendMessage!(userMessage);
      }

      // Always save chat history after a response
      _saveChatHistory();
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
        _isTyping = false;
      });

      // Show API key dialog if API key is missing
      if (e.toString().contains('API key is required') &&
          widget.useApiService &&
          mounted) {
        _showApiKeyDialog(context);
      }
    } finally {
      setTyping(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(context.spacing.m),
      child: Column(
        children: [
          // Chat messages area - now expanded to take available space
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest
                    .withValues(alpha: context.alpha.a30),
                borderRadius: BorderRadius.circular(context.radius.xl),
              ),
              padding: EdgeInsets.all(context.spacing.s),
              child:
                  _messages.isEmpty
                      ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isApiKeyMissing) ...[
                              ElevatedButton(
                                onPressed: () {
                                  // Show a dialog to input API key
                                  _showApiKeyDialog(context);
                                },
                                child: const Text('Set API Key'),
                              ),
                            ],
                          ],
                        ),
                      )
                      : ListView.builder(
                        controller: _scrollController,
                        itemCount: _messages.length,
                        reverse: false,
                        itemBuilder: (context, index) {
                          final item = _messages[index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildChatMessage(item),
                              if (index < _messages.length - 1)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: context.spacing.xxs,
                                    horizontal: context.spacing.s,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant
                                        .withValues(alpha: context.alpha.a30),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
            ),
          ),
          SizedBox(height: context.spacing.xs),

          // Typing indicator or error message
          if (_isTyping || _errorMessage != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: EdgeInsets.all(context.spacing.xs),
                        decoration: BoxDecoration(
                          color:
                              _errorMessage != null
                                  ? Theme.of(context).colorScheme.errorContainer
                                  : Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(
                            context.radius.xl,
                          ),
                        ),
                        child:
                            _errorMessage != null
                                ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      size: 16,
                                      color:
                                          Theme.of(context).colorScheme.error,
                                    ),
                                    SizedBox(width: context.spacing.xs),
                                    Flexible(
                                      child: Text(
                                        _errorMessage!,
                                        style: TextStyle(
                                          color:
                                              Theme.of(
                                                context,
                                              ).colorScheme.error,
                                          fontSize: 12,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        softWrap: true,
                                      ),
                                    ),
                                  ],
                                )
                                : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(width: 4),
                                    _buildDot(),
                                    _buildDot(),
                                    _buildDot(),
                                  ],
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Input field, model selector, and send button
          Row(
            children: [
              Expanded(
                child: Focus(
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent &&
                        (event.logicalKey == LogicalKeyboardKey.enter ||
                            event.logicalKey ==
                                LogicalKeyboardKey.numpadEnter)) {
                      final shift = HardwareKeyboard.instance.isShiftPressed;
                      // Shift+Enter inserts newline; Enter sends
                      if (shift) {
                        _insertNewlineAtCursor();
                        return KeyEventResult.handled;
                      }
                      if (!shift && !_isStreaming) {
                        _handleSendMessage();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: _messageController,
                    enabled: !_isStreaming,
                    decoration: InputDecoration(
                      hintText:
                          _isStreaming
                              ? 'Receiving response...'
                              : 'Message ${_getCurrentModelDisplayName()}...',
                      hintStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: context.alpha.a70),
                      ),
                      filled: true,
                      fillColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(context.radius.xxl),
                        borderSide: BorderSide.none,
                      ),
                      // Smaller text area like ChatGPT
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: context.spacing.s,
                        vertical: context.spacing.xs,
                      ),
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _handleSendMessage(),
                  ),
                ),
              ),
              SizedBox(width: context.spacing.xs),
              // Model selection button
              Container(
                // Smaller button than header height
                height: 36,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(context.radius.xxl),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: context.alpha.a20),
                  ),
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.model_training,
                    color: Theme.of(context).colorScheme.onSurface.withValues(
                      alpha: context.alpha.a70,
                    ),
                  ),
                  onPressed: _showModelSelector,
                  tooltip: 'Select model',
                  iconSize: context.sizes.iconS,
                ),
              ),
              SizedBox(width: context.spacing.xs),
              // Send/Stop button
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color:
                      _isStreaming
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (_isStreaming
                              ? Theme.of(context).colorScheme.error
                              : Theme.of(context).colorScheme.primary)
                          .withValues(alpha: context.alpha.a30),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(
                    _isStreaming ? Icons.stop_rounded : Icons.send_rounded,
                    color:
                        _isStreaming
                            ? Theme.of(context).colorScheme.onError
                            : Theme.of(context).colorScheme.onPrimary,
                  ),
                  onPressed: _handleSendMessage,
                  tooltip: _isStreaming ? 'Stop response' : 'Send message',
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  iconSize: context.sizes.iconM,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Build a single chat message (ChatGPT-like: no avatars, no bubbles)
  Widget _buildChatMessage(ChatMessage message) {
    final isEditing = _editingMessageId == message.id;
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: context.spacing.s,
        horizontal: context.spacing.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: message.isUser ? 'User' : 'Agent',
                  style:
                      Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: context.alpha.a70),
                      ) ??
                      TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface
                            .withValues(alpha: context.alpha.a70),
                      ),
                ),
                const TextSpan(text: '\n'),
                TextSpan(
                  text: message.text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (message.isUser) ...[
            SizedBox(height: context.spacing.xs),
            if (isEditing)
              _buildInlineEditor(message)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _beginInlineEdit(message),
                  icon: Icon(Icons.edit, size: context.sizes.iconXs),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.spacing.xs,
                      vertical: context.spacing.xxs,
                    ),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildInlineEditor(ChatMessage message) {
    _editController ??= TextEditingController(text: message.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _editController,
          minLines: 1,
          maxLines: 6,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: context.spacing.s,
              vertical: context.spacing.xs,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.radius.l),
            ),
          ),
        ),
        SizedBox(height: context.spacing.xs),
        Row(
          children: [
            ElevatedButton(
              onPressed: () => _saveInlineEdit(message),
              child: const Text('Save & Regenerate'),
            ),
            SizedBox(width: context.spacing.xs),
            TextButton(
              onPressed: _cancelInlineEdit,
              child: const Text('Cancel'),
            ),
          ],
        ),
      ],
    );
  }

  void _beginInlineEdit(ChatMessage message) {
    setState(() {
      _editingMessageId = message.id;
      _editController?.dispose();
      _editController = TextEditingController(text: message.text);
    });
  }

  void _cancelInlineEdit() {
    setState(() {
      _editingMessageId = null;
      _editController?.dispose();
      _editController = null;
    });
  }

  void _saveInlineEdit(ChatMessage message) {
    final newText = _editController?.text.trim() ?? '';
    if (newText.isEmpty) {
      _cancelInlineEdit();
      return;
    }

    // Truncate conversation up to the edited user message
    final messageIndex = _messages.indexWhere((m) => m.id == message.id);
    if (messageIndex == -1) {
      _cancelInlineEdit();
      return;
    }

    setState(() {
      _messages = _messages.sublist(0, messageIndex);
      _editingMessageId = null;
      _editController?.dispose();
      _editController = null;
    });

    // Save truncated history
    _saveChatHistory();
    if (_chatService != null) {
      _updateChatServiceWithMessages();
    }

    // Put edited text into main input and send to regenerate assistant reply
    _messageController.text = newText;
    _handleSendMessage();
  }

  // Get display name for current model
  String _getCurrentModelDisplayName() {
    if (_currentModelName == null ||
        _currentModelName!.isEmpty ||
        _currentModelName == 'No Model') {
      return 'AI';
    }

    // Simplify model names for display
    final modelName = _currentModelName!;
    if (modelName.contains('deepseek')) {
      return 'DeepSeek';
    } else if (modelName.contains('claude')) {
      return 'Claude';
    } else if (modelName.contains('gpt')) {
      return 'GPT';
    } else if (modelName.contains('llama')) {
      return 'Llama';
    }

    // Return first word of model name as fallback
    return modelName.split('-').first.split('/').last;
  }

  // Show model selection dropdown
  void _showModelSelector() async {
    try {
      final settings = await UserSettingsService.loadSettings();
      final availableModels = _getAvailableModels();

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        builder:
            (context) => Container(
              padding: EdgeInsets.all(context.spacing.m),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Model',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: context.spacing.m),
                  ...availableModels.map(
                    (model) => ListTile(
                      leading: Icon(
                        Icons.model_training,
                        color:
                            model == settings.siliconflowModel
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurface
                                    .withValues(alpha: context.alpha.a60),
                      ),
                      title: Text(model),
                      trailing:
                          model == settings.siliconflowModel
                              ? Icon(
                                Icons.check,
                                color: Theme.of(context).colorScheme.primary,
                              )
                              : null,
                      onTap: () {
                        Navigator.pop(context);
                        _changeModel(model);
                      },
                    ),
                  ),
                ],
              ),
            ),
      );
    } catch (e) {
      debugPrint('Error showing model selector: $e');
    }
  }

  // Get list of available models
  List<String> _getAvailableModels() {
    return [
      'deepseek-ai/DeepSeek-V2.5',
      'Qwen/Qwen2.5-72B-Instruct',
      'meta-llama/Meta-Llama-3.1-405B-Instruct',
      'meta-llama/Meta-Llama-3.1-70B-Instruct',
      'meta-llama/Meta-Llama-3.1-8B-Instruct',
      'Tongyi-Zhiwen/QwenLong-L1-32B',
    ];
  }

  // Change the current model
  void _changeModel(String newModel) async {
    try {
      final settings = await UserSettingsService.loadSettings();
      final updatedSettings = settings.copyWith(siliconflowModel: newModel);
      await UserSettingsService.saveSettings(updatedSettings);

      setState(() {
        _currentModelName = newModel;
      });

      // Update chat service with new model
      if (_chatService != null) {
        _chatService!.updateFromSettings(updatedSettings);
        _updateChatServiceWithMessages();
      }

      // Notify settings change
      EventBus().fireSettingsEvent(SettingsUpdatedEvent(modelName: newModel));

      debugPrint('Model changed to: $newModel');
    } catch (e) {
      debugPrint('Error changing model: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to change model: $e')));
      }
    }
  }

  // Build a typing indicator dot with animation
  Widget _buildDot() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 2),
      height: 8,
      width: 8,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
        shape: BoxShape.circle,
      ),
    );
  }

  // Show dialog to set API key
  Future<void> _showApiKeyDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('API Key Required'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Please set your Siliconflow API key in the Settings page to continue using the chat feature.',
              ),
              const SizedBox(height: 16),
              const Text(
                'You can get an API key from the Siliconflow website.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: const Text('Go to Settings'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                // Navigate to the settings page
                Navigator.pushNamed(context, '/settings');
              },
            ),
          ],
        );
      },
    );
  }

  /// Update the model name and reinitialize the chat service if needed
  void updateModelName(String modelName) async {
    if (_currentModelName == modelName) return;

    _currentModelName = modelName;
    debugPrint('ChatWidget model updated to: $modelName');

    // If we have a chat service, update settings with the new model
    if (_chatService != null) {
      try {
        final settings = await UserSettingsService.loadSettings();
        final updatedSettings = settings.copyWith(siliconflowModel: modelName);

        // Create a new chat service with updated settings
        _chatService = ChatService(settings: updatedSettings);
        _updateChatServiceWithMessages();

        // Notify about model change
        EventBus().fireSettingsEvent(
          SettingsUpdatedEvent(modelName: modelName),
        );

        debugPrint(
          'ChatService updated with model: $modelName and event fired',
        );
      } catch (e) {
        debugPrint('Error updating model in ChatWidget: $e');
      }
    }
  }
}
