import 'package:flutter/foundation.dart';
import 'package:app/features/chat/application/session/chat_session.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart' as models;
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart' as settings;
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';

class ChatSessionManager {
  ChatSessionManager._();
  static final ChatSessionManager instance = ChatSessionManager._();

  final Map<String, ChatSession> _sessions = {};

  Future<ChatSession> getOrCreate(String chatId) async {
    if (_sessions.containsKey(chatId)) return _sessions[chatId]!;
    final UserSettings s = await UserSettingsService.loadSettings();
    final session = ChatSession(chatId: chatId, settings: s);
    _sessions[chatId] = session;
    return session;
  }

  ChatSession? get(String chatId) => _sessions[chatId];

  void disposeSession(String chatId) {
    final s = _sessions.remove(chatId);
    s?.dispose();
  }
}

