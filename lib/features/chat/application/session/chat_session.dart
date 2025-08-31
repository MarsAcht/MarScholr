import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:app/features/chat/presentation/widgets/chat_widget.dart';
import 'package:app/features/chat/application/services/chat_service.dart';
import 'package:app/features/chat/application/services/chat_history_service.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';

class ChatSession extends ChangeNotifier {
  final String chatId;
  final ChatService _service;

  final List<ChatMessage> _messages = [];
  bool _isStreaming = false;
  bool _isTyping = false;
  String? _error;

  // Streaming control
  Stream<String>? _currentStream;
  StreamSubscription<String>? _subscription;
  bool _shouldCancel = false;

  // Save rate limiting
  DateTime? _lastSave;

  ChatSession({required this.chatId, required UserSettings settings})
      : _service = ChatService(settings: settings) {
    _loadHistory();
  }

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isStreaming => _isStreaming;
  bool get isTyping => _isTyping;
  String? get error => _error;

  Future<void> _loadHistory() async {
    try {
      final history = await ChatHistoryService.loadChatHistory(chatId);
      if (history != null) {
        _messages
          ..clear()
          ..addAll(history.messages);
        notifyListeners();
      }
    } catch (_) {}
  }

  void setTyping(bool value) {
    if (_isTyping == value) return;
    _isTyping = value;
    notifyListeners();
  }

  void addUserMessage(String text) {
    _messages.add(ChatMessage(text: text, isUser: true));
    notifyListeners();
    _saveHistory();
  }

  void _addOrUpdateAssistant(String content, {required bool streaming}) {
    if (streaming && _messages.isNotEmpty && !_messages.last.isUser) {
      final last = _messages.removeLast();
      _messages.add(ChatMessage(text: content, isUser: false, timestamp: last.timestamp, id: last.id));
    } else {
      _messages.add(ChatMessage(text: content, isUser: false));
    }
    notifyListeners();
  }

  Future<void> sendMessage(String userMessage) async {
    if (_isStreaming) return;
    setTyping(true);
    _error = null;
    _shouldCancel = false;
    _isStreaming = true;
    notifyListeners();

    try {
      // Always refresh service from settings for fresh API key
      final settings = await UserSettingsService.loadSettings();
      _service.updateFromSettings(settings);
      if ((settings.siliconflowApiKey ?? '').isEmpty) {
        throw Exception('API key is required');
      }

      addUserMessage(userMessage);

      String acc = '';
      _currentStream = _service.sendMessageStream(userMessage);
      _subscription = _currentStream!.listen(
        (chunk) {
          if (_shouldCancel) return;
          acc += chunk;
          _addOrUpdateAssistant(acc.trimLeft(), streaming: true);
        },
        onError: (e) {
          if (_shouldCancel) return;
          _error = 'Streaming error: $e';
          _isStreaming = false;
          _isTyping = false;
          notifyListeners();
        },
        onDone: () {
          _isStreaming = false;
          _isTyping = false;
          _currentStream = null;
          _subscription = null;
          notifyListeners();
          if (!_shouldCancel) _saveHistory();
        },
        cancelOnError: true,
      );
    } catch (e) {
      _error = 'Error: $e';
      _isStreaming = false;
      _isTyping = false;
      notifyListeners();
    }
  }

  void cancelStreaming() {
    _shouldCancel = true;
    _subscription?.cancel();
    _subscription = null;
    _currentStream = null;
    if (_isStreaming) {
      _isStreaming = false;
      _isTyping = false;
      notifyListeners();
    }
  }

  Future<void> _saveHistory() async {
    final now = DateTime.now();
    if (_lastSave != null && now.difference(_lastSave!).inMilliseconds < 800) {
      Future.delayed(const Duration(milliseconds: 900), _forceSave);
      return;
    }
    await _forceSave();
  }

  Future<void> _forceSave() async {
    _lastSave = DateTime.now();
    try {
      await ChatHistoryService.updateChatWithMessages(chatId, _messages);
    } catch (_) {}
  }

  @override
  void dispose() {
    cancelStreaming();
    super.dispose();
  }
}

