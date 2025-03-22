import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../widgets/chat_widget.dart';
import '../models/user_settings.dart';

/// Service for interacting with the chat completion API
class ChatService {
  static const String _baseUrl = 'https://api.siliconflow.cn/v1/chat/completions';
  
  /// Model configuration parameters
  String _model;
  bool _stream;
  int _maxTokens;
  double _temperature;
  double _topP;
  int _topK;
  double _frequencyPenalty;
  int _n;
  
  /// User settings reference for dynamic updates
  UserSettings? _settings;

  ChatService({
    String model = 'No Model',
    bool stream = false,
    int maxTokens = 512,
    double temperature = 0.7,
    double topP = 0.7,
    int topK = 50,
    double frequencyPenalty = 0.5,
    int n = 1,
    UserSettings? settings,
  }) : _model = model,
       _stream = stream,
       _maxTokens = maxTokens,
       _temperature = temperature,
       _topP = topP,
       _topK = topK,
       _frequencyPenalty = frequencyPenalty,
       _n = n,
       _settings = settings {
    // If settings are provided, use them to initialize parameters
    if (_settings != null) {
      _updateFromSettings();
    }
  }

  /// Store the conversation history
  final List<Map<String, dynamic>> _messages = [];

  /// Add a user message to the conversation history
  void addUserMessage(String content) {
    _messages.add({
      'role': 'user',
      'content': content,
    });
  }

  /// Add an assistant message to the conversation history
  void addAssistantMessage(String content) {
    _messages.add({
      'role': 'assistant',
      'content': content,
    });
  }

  /// Clear the conversation history
  void clearConversation() {
    _messages.clear();
  }

  /// Get the current conversation history
  List<Map<String, dynamic>> get messages => List.unmodifiable(_messages);

  /// Get the current model
  String get model => _model;
  
  /// Update service from UserSettings
  void updateFromSettings(UserSettings settings) {
    _settings = settings;
    _updateFromSettings();
  }
  
  /// Internal method to update parameters from settings
  void _updateFromSettings() {
    if (_settings == null) return;
    
    _model = _settings!.siliconflowModel;
    _maxTokens = _settings!.maxTokens;
    _temperature = _settings!.temperature;
    _topP = _settings!.topP;
    _topK = _settings!.topK;
    _frequencyPenalty = _settings!.frequencyPenalty;
    
    debugPrint('ChatService updated with model: $_model from settings');
  }

  /// Send a message to the chat API and get a response
  Future<String> sendMessage(String userMessage) async {
    try {
      // Log current model before refreshing settings
      debugPrint('Current model before refreshing settings: $_model');
      
      // Load the latest settings to get the current API key
      if (_settings == null) {
        _settings = await UserSettingsService.loadSettings();
        _updateFromSettings(); // Update model and other parameters
      } else {
        // Refresh settings to ensure we have the latest API key
        try {
          final previousModel = _model;
          _settings = await UserSettingsService.loadSettings();
          _updateFromSettings(); // Update model and other parameters
          
          // Log if model changed
          if (previousModel != _model) {
            debugPrint('Model changed during refresh: $previousModel -> $_model');
          }
        } catch (e) {
          debugPrint('Error refreshing settings: $e');
        }
      }
      
      // Check if API key is available
      final String? apiKey = _settings?.siliconflowApiKey;
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('API key is not set. Please provide an API key in settings.');
      }
      
      // Add user message to history
      addUserMessage(userMessage);

      // Validate model name before request
      if (_model.isEmpty || _model == 'No Model' || _model == 'None') {
        throw Exception('No valid model is selected. Please select a model in settings.');
      }

      debugPrint('Sending request with model: $_model');
      
      // Prepare request body
      final Map<String, dynamic> requestBody = {
        'model': _model,
        'messages': _messages,
        'stream': _stream,
        'max_tokens': _maxTokens,
        'temperature': _temperature,
        'top_p': _topP,
        'top_k': _topK,
        'frequency_penalty': _frequencyPenalty,
        'n': _n,
      };

      // Make API request
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      // Handle response
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        
        // Extract assistant message
        if (data.containsKey('choices') && 
            data['choices'] is List && 
            data['choices'].isNotEmpty) {
          
          final String assistantMessage = data['choices'][0]['message']['content'];
          
          // Add assistant response to history
          addAssistantMessage(assistantMessage);
          
          return assistantMessage;
        } else {
          throw Exception('Invalid response format from API');
        }
      } else {
        throw Exception('API request failed with status: ${response.statusCode}, body: ${response.body}');
      }
    } catch (e) {
      debugPrint('Error sending message: $e');
      throw Exception('Failed to communicate with chat API: $e');
    }
  }

  /// Convert API response to ChatMessage objects
  List<ChatMessage> getMessagesAsChatMessages() {
    return _messages.map((msg) {
      final bool isUser = msg['role'] == 'user';
      return ChatMessage(
        text: msg['content'], 
        isUser: isUser,
      );
    }).toList();
  }
}
