import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';
import '../services/chat_service.dart';
import '../services/api_key_manager.dart';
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

  const ChatWidget({
    Key? key,
    this.placeholderText = 'Ask me anything about your project or LaTeX!',
    this.onSendMessage,
    this.initialMessages,
    this.useApiService = false,
    this.apiKey,
  }) : super(key: key);

  @override
  ChatWidgetState createState() => ChatWidgetState();
}

class ChatWidgetState extends State<ChatWidget> {
  // Controller for the chat input field
  final TextEditingController _messageController = TextEditingController();
  late List<ChatMessage> _messages;
  bool _isTyping = false;
  
  // Chat service for API communication
  ChatService? _chatService;
  bool _isApiKeyMissing = false;
  String? _errorMessage;
  String _currentModel = 'No Model'; // Default model name

  @override
  void initState() {
    super.initState();
    _messages = widget.initialMessages ?? [];
    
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
      
      // Update the current model from settings immediately
      setState(() {
        _currentModel = settings?.siliconflowModel ?? 'No Model';
      });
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
    
    // Load conversation history if we have an API key
    if (!_isApiKeyMissing) {
      _loadConversationHistory();
    }
    
    // Update the current model from the chat service
    setState(() {
      _currentModel = _chatService!.model;
    });
  }
  
  void _loadConversationHistory() {
    if (_chatService != null && _messages.isEmpty) {
      final serviceMessages = _chatService!.getMessagesAsChatMessages();
      if (serviceMessages.isNotEmpty) {
        setState(() {
          _messages = serviceMessages;
        });
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  /// Add a user message to the chat
  void addUserMessage(String message) {
    if (message.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: message, isUser: true));
    });
  }

  /// Add an assistant message to the chat
  void addAssistantMessage(String message) {
    setState(() {
      _messages.add(ChatMessage(text: message, isUser: false));
    });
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
    
    if (mounted) {
      setState(() {
        // Update the current model display
        if (_chatService != null) {
          _currentModel = _chatService!.model;
        }
      });
    }
  }
  
  /// Start a new chat conversation
  void _startNewChat() {
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start New Chat'),
        content: const Text('This will clear your current conversation. Are you sure you want to start a new chat?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _messages.clear();
                _errorMessage = null;
              });
              
              // Clear conversation in chat service too
              if (_chatService != null) {
                _chatService!.clearConversation();
                
                // Update from settings to ensure we have the latest model
                updateModelSettings();
              }
            },
            child: const Text('Start New'),
          ),
        ],
      ),
    );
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
        final response = await _chatService!.sendMessage(userMessage);
        addAssistantMessage(response);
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
          // Chat header with title and new chat button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.chat, color: AppTheme.text, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'AI Assistant',
                    style: TextStyle(
                      color: AppTheme.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  // Model indicator
                  if (widget.useApiService)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.model_training,
                            color: AppTheme.textSecondary,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _currentModel,
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  // New chat button
                  ElevatedButton.icon(
                    onPressed: _startNewChat,
                    icon: Icon(Icons.add_comment, size: 16, color: Colors.white),
                    label: Text('New Chat'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      textStyle: const TextStyle(fontSize: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          
          // Typing indicator or error message
          if (_isTyping || _errorMessage != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    Container(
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
                              Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: AppTheme.warning,
                                  fontSize: 12,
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
              child: Text(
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
        _currentModel = _chatService!.model;
      });
    } catch (e) {
      debugPrint('Error updating settings: $e');
    }
  }
  
  // Update the model and other settings
  Future<void> updateModelSettings() async {
    try {
      final settings = await UserSettingsService.loadSettings();
      if (_chatService != null) {
        _chatService!.updateFromSettings(settings);
        setState(() {
          _currentModel = _chatService!.model;
        });
      }
    } catch (e) {
      debugPrint('Error updating model settings: $e');
    }
  }
  

}
