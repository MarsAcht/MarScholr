import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';
import '../services/chat_service.dart';
import '../services/api_key_manager.dart';
import '../services/chat_history_service.dart';
import '../services/event_bus.dart';
import '../models/user_settings.dart';
import '../app_state.dart';

/// Model class for chat messages
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.isUser, DateTime? timestamp})
    : timestamp = timestamp ?? DateTime.now();
}

/// A widget for displaying and interacting with a chat interface
class ChatWidget extends StatefulWidget {
  final String placeholderText;
  final Function(String)? onSendMessage;
  final List<ChatMessage>? initialMessages;
  final bool useApiService;
  final String? apiKey;
  final String? chatId; // Chat ID for saving/loading history
  final String? modelName; // Model name to use for this chat

  const ChatWidget({
    Key? key,
    this.placeholderText = 'Ask me anything about your project or LaTeX!',
    this.onSendMessage,
    this.initialMessages,
    this.useApiService = false,
    this.apiKey,
    this.chatId,
    this.modelName,
  }) : super(key: key);

  @override
  ChatWidgetState createState() => ChatWidgetState();
}

class ChatWidgetState extends State<ChatWidget> {
  // Controller for the chat input field
  final TextEditingController _messageController = TextEditingController();
  late List<ChatMessage> _messages = [];
  bool _isTyping = false;
  
  // Last save timestamp to avoid too frequent saves
  DateTime? _lastSave;
  
  // Chat service for API communication
  ChatService? _chatService;
  bool _isApiKeyMissing = false;
  String? _errorMessage;
  
  // Chat history ID
  String? _chatId;
  
  // Current model name
  String? _currentModelName;

  @override
  void initState() {
    super.initState();
    _chatId = widget.chatId;
    _currentModelName = widget.modelName;
    
    // Initialize messages list from initial messages or empty list
    _messages = widget.initialMessages?.toList() ?? [];
    debugPrint('ChatWidget initialized with chatId: $_chatId, initial messages count: ${_messages.length}');
    
    // If we have a chat ID, load messages from history
    if (_chatId != null && _chatId!.isNotEmpty) {
      _loadChatHistory();
    }
    
    // Initialize chat service if enabled
    if (widget.useApiService) {
      _initializeChatService();
    }
    
    // Add a post-frame callback to initialize API key from app state after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.useApiService && mounted) {
        final appState = Provider.of<AppState>(context, listen: false);
        if (appState.siliconflowApiKey != null && appState.siliconflowApiKey!.isNotEmpty) {
          _updateApiKey(appState.siliconflowApiKey!);
        }
      }
    });
  }
  
  Future<void> _initializeChatService() async {
    UserSettings? settings;
    String? apiKey;
    
    // Try to get settings first - this is the primary storage
    try {
      settings = await UserSettingsService.loadSettings();
      apiKey = settings.siliconflowApiKey;
      
      // If widget has a model name specified, update the settings
      if (widget.modelName != null && widget.modelName!.isNotEmpty && widget.modelName != 'No Model') {
        settings = settings.copyWith(siliconflowModel: widget.modelName);
      }
      
    } catch (e) {
      debugPrint('Error loading user settings: $e');
    }
    
    // Use widget API key if provided
    if (widget.apiKey != null && widget.apiKey!.isNotEmpty) {
      apiKey = widget.apiKey;
      
      // Update settings with the widget API key
      if (settings != null) {
        settings = settings.copyWith(siliconflowApiKey: apiKey);
        await UserSettingsService.saveSettings(settings);
      }
    } 
    // If no API key in settings, try the legacy storage
    else if (apiKey == null || apiKey.isEmpty) {
      final savedApiKey = await ApiKeyManager.getSiliconflowApiKey();
      if (savedApiKey != null && savedApiKey.isNotEmpty) {
        apiKey = savedApiKey;
        
        // If we found a key in the old storage, update settings
        if (settings != null) {
          settings = settings.copyWith(siliconflowApiKey: apiKey);
          await UserSettingsService.saveSettings(settings);
        }
      }
    }
    
    // Create the chat service with the settings
    _chatService = ChatService(settings: settings);
    
    // Set the API key missing flag based on whether we have a key
    _isApiKeyMissing = apiKey == null || apiKey.isEmpty;
    
    // Update chat service with current messages if we have an API key
    if (!_isApiKeyMissing) {
      _updateChatServiceWithMessages();
    }
    
    // Update the current model from the chat service
    setState(() {
      // Model name no longer stored here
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
    
    debugPrint('Updated chat service with ${_messages.length} messages from chat history');
  }

  @override
  void didUpdateWidget(ChatWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // If the chatId changed, load the new chat history
    if (widget.chatId != oldWidget.chatId) {
      debugPrint('ChatWidget chatId changed from ${oldWidget.chatId} to ${widget.chatId}');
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
    // Save chat history before disposing
    if (_messages.isNotEmpty && _chatId != null && _chatId!.isNotEmpty) {
      debugPrint('Saving chat history before dispose: ${_messages.length} messages for chat $_chatId');
      _forceSaveChatHistory();
    }
    _messageController.dispose();
    super.dispose();
  }

  /// Add a user message to the chat
  void addUserMessage(String message) {
    if (message.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: message, isUser: true));
    });
    
    debugPrint('Added user message, now have ${_messages.length} messages');
    // Save chat history if we have a chat ID
    _saveChatHistory();
  }

  /// Add an assistant message to the chat
  void addAssistantMessage(String message) {
    setState(() {
      _messages.add(ChatMessage(text: message, isUser: false));
    });
    
    debugPrint('Added assistant message, now have ${_messages.length} messages');
    // Save chat history if we have a chat ID 
    _saveChatHistory();
  }

  /// Set the typing indicator visibility
  void setTyping(bool isTyping) {
    setState(() {
      _isTyping = isTyping;
    });
  }

  /// Update the API key used by the chat service
  void _updateApiKey(String apiKey) {
    if (apiKey.isEmpty) return;
    
    // We don't need to set the API key in the ChatService anymore
    // as it will read from settings each time it makes a request
    if (_chatService == null) {
      _chatService = ChatService();
    }
    
    _isApiKeyMissing = false;
    _errorMessage = null;
    
    // Initialize the chat service with current messages
    _updateChatServiceWithMessages();
    
    if (mounted) {
      setState(() {
        // Update the current model display
        // Model information now stored in ChatPage
      });
    }
  }
  


  /// Load chat history from storage
  Future<void> _loadChatHistory() async {
    if (_chatId == null || _chatId!.isEmpty) return;
    
    debugPrint('Loading chat history for $_chatId');
    try {
      final chatHistory = await ChatHistoryService.loadChatHistory(_chatId!);
      if (chatHistory != null) {
        debugPrint('Loaded chat history with ${chatHistory.messages.length} messages');
        setState(() {
          _messages = chatHistory.messages;
        });
        
        // If using API service, update the chat service with the loaded messages
        if (_chatService != null) {
          _updateChatServiceWithMessages();
        }
        
        // If loaded an empty history but we have initial messages, use those and save them
        if (_messages.isEmpty && widget.initialMessages != null && widget.initialMessages!.isNotEmpty) {
          setState(() {
            _messages = widget.initialMessages!;
          });
          _forceSaveChatHistory();
        }
      } else {
        debugPrint('No chat history found, using initial messages if available');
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
    debugPrint('Saving chat history: ${_messages.length} messages for chat $_chatId');
    
    // Save and wait for completion
    try {
      final result = await ChatHistoryService.updateChatWithMessages(_chatId!, _messages);
      debugPrint('Saved chat history successfully. Chat history now has ${result.messages.length} messages');
      
      // Fire an event to notify listeners (like the sidebar) that a chat has been updated
      EventBus().fireChatEvent(ChatUpdatedEvent(
        chatId: _chatId!,
        messageCount: _messages.length,
      ));
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }

  /// Handle sending a message
  void _handleSendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final userMessage = _messageController.text;
    _messageController.clear();
    
    // Add user message to UI
    addUserMessage(userMessage);
    setTyping(true);
    setState(() {
      _errorMessage = null;
    });
    
    // Check for API key when using API service
    if (widget.useApiService && _isApiKeyMissing) {
      setState(() {
        _errorMessage = 'Please set your API key in settings';
        _isTyping = false;
      });
      _showApiKeyDialog(context);
      return;
    }
    
    try {
      // If using API service
      if (widget.useApiService && _chatService != null) {
        // Make sure the chat service has all previous messages before sending the new one
        _updateChatServiceWithMessages();
        
        final response = await _chatService!.sendMessage(userMessage);
        addAssistantMessage(response);
        // Explicitly save chat history after getting response
        _saveChatHistory();
      }
      // If an external handler is provided
      else if (widget.onSendMessage != null) {
        widget.onSendMessage!(userMessage);
      }
      // Default simulation fallback
      else {
        await Future.delayed(const Duration(seconds: 1));
        addAssistantMessage(
          'I received your message: "$userMessage". This is a simulated response from the AI assistant.'
        );
        // Explicitly save chat history after simulated response
        _saveChatHistory();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
      });
    } finally {
      setTyping(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 16.0,
      opacity: 0.15,
      blurSigma: 8.0,
      borderColor: Colors.white.withOpacity(0.3),
      borderWidth: 1.0,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Chat messages area - now expanded to take available space
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: _messages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.placeholderText,
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (_isApiKeyMissing) ...[  
                          const SizedBox(height: 16),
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
                    itemCount: _messages.length,
                    reverse: false,
                    itemBuilder: (context, index) {
                      return _buildChatMessage(_messages[index]);
                    },
                  ),
            ),
          ),
          const SizedBox(height: 8),
          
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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _errorMessage != null 
                              ? AppTheme.warning.withOpacity(0.2) 
                              : AppTheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _errorMessage != null
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.error_outline, 
                                  size: 16, 
                                  color: AppTheme.warning,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      color: AppTheme.warning,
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
            
          // Input field and send button
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  decoration: InputDecoration(
                    hintText: 'Type your message...',
                    hintStyle: TextStyle(
                      color: AppTheme.textSecondary,
                    ),
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  style: TextStyle(color: AppTheme.text),
                  onSubmitted: (_) => _handleSendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: AppTheme.accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accent.withOpacity(0.3),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(Icons.send_rounded, color: Colors.white),
                  onPressed: _handleSendMessage,
                  tooltip: 'Send message',
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(),
                  iconSize: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Build a single chat message bubble
  Widget _buildChatMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            CircleAvatar(
              backgroundColor: AppTheme.accent,
              radius: 16,
              child: Icon(Icons.assistant, size: 18, color: Colors.white),
            ),
            SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: message.isUser
                    ? AppTheme.accent.withOpacity(0.7)
                    : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: SelectableText(
                message.text,
                style: TextStyle(
                  color: message.isUser ? Colors.white : AppTheme.text,
                ),
              ),
            ),
          ),
          if (message.isUser) ...[
            SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.white.withOpacity(0.2),
              radius: 16,
              child: Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  // Build a typing indicator dot with animation
  Widget _buildDot() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 2),
      height: 8,
      width: 8,
      decoration: BoxDecoration(
        color: AppTheme.textSecondary,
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
                'Please set your Siliconflow API key in the Settings page to continue using the chat feature.'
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
  
  // Set API key programmatically
  Future<void> setApiKey(String apiKey) async {
    if (apiKey.isEmpty) return;
    
    // Save to legacy storage for backward compatibility
    await ApiKeyManager.saveSiliconflowApiKey(apiKey);
    
    // Update app state if available
    if (mounted) {
      try {
        final appState = Provider.of<AppState>(context, listen: false);
        appState.setSiliconflowApiKey(apiKey);
      } catch (e) {
        debugPrint('Error updating AppState: $e');
      }
    }
    
    // Update settings - this is the primary storage now
    try {
      final settings = await UserSettingsService.loadSettings();
      final updatedSettings = settings.copyWith(siliconflowApiKey: apiKey);
      await UserSettingsService.saveSettings(updatedSettings);
      
      // Initialize chat service if needed
      if (_chatService == null) {
        _chatService = ChatService(settings: updatedSettings);
      } else {
        // Update the chat service with the current settings
        _chatService!.updateFromSettings(updatedSettings);
      }
      
      // Update UI state
      setState(() {
        _isApiKeyMissing = false;
        _errorMessage = null;
      });
    } catch (e) {
      debugPrint('Error updating settings: $e');
    }
  }
  
  /// Update the model name and reinitialize the chat service if needed
  void updateModelName(String modelName) async {
    if (_currentModelName == modelName) return;
    
    _currentModelName = modelName;
    debugPrint('ChatWidget model updated to: $modelName');
    
    // If we have a chat service, update its model
    if (_chatService != null) {
      try {
        // First, load current settings
        final settings = await UserSettingsService.loadSettings();
        
        // Create a copy of settings with the new model
        final updatedSettings = settings.copyWith(siliconflowModel: modelName);
        
        // Update the chat service with the new settings
        _chatService!.updateFromSettings(updatedSettings);
        
        // Update message history in the chat service
        _updateChatServiceWithMessages();
        
        debugPrint('ChatService updated with model: $modelName');
      } catch (e) {
        debugPrint('Error updating model in ChatWidget: $e');
      }
    }
  }
}
