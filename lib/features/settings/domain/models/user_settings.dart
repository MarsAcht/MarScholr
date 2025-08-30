import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/core/services/event_bus.dart';

/// Model class for user settings
class UserSettings {
  /// API related settings
  String? siliconflowApiKey;
  String siliconflowModel;
  int maxTokens;
  double temperature;
  double topP;
  int topK;
  double frequencyPenalty;

  /// UI settings
  bool darkMode;
  String editorTheme;

  static const String defaultModel = 'None';

  /// Other settings as needed
  Map<String, dynamic> additionalSettings;

  UserSettings({
    this.siliconflowApiKey,
    this.siliconflowModel = defaultModel,
    this.maxTokens = 4096,
    this.temperature = 0.7,
    this.topP = 0.7,
    this.topK = 50,
    this.frequencyPenalty = 0.5,
    this.darkMode = true,
    this.editorTheme = 'default',
    this.additionalSettings = const {},
  });

  /// Create settings from JSON map
  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      siliconflowApiKey: json['siliconflowApiKey'],
      siliconflowModel: json['siliconflowModel'] ?? defaultModel,
      maxTokens: json['maxTokens'] ?? 4096,
      temperature: (json['temperature'] ?? 0.7).toDouble(),
      topP: (json['topP'] ?? 0.7).toDouble(),
      topK: json['topK'] ?? 50,
      frequencyPenalty: (json['frequencyPenalty'] ?? 0.5).toDouble(),
      darkMode: json['darkMode'] ?? true,
      editorTheme: json['editorTheme'] ?? 'default',
      additionalSettings: json['additionalSettings'] ?? {},
    );
  }

  /// Convert settings to JSON map
  Map<String, dynamic> toJson() {
    return {
      'siliconflowApiKey': siliconflowApiKey,
      'siliconflowModel': siliconflowModel,
      'maxTokens': maxTokens,
      'temperature': temperature,
      'topP': topP,
      'topK': topK,
      'frequencyPenalty': frequencyPenalty,
      'darkMode': darkMode,
      'editorTheme': editorTheme,
      'additionalSettings': additionalSettings,
    };
  }

  /// Create a copy of settings with some changes
  UserSettings copyWith({
    String? siliconflowApiKey,
    String? siliconflowModel,
    int? maxTokens,
    double? temperature,
    double? topP,
    int? topK,
    double? frequencyPenalty,
    bool? darkMode,
    String? editorTheme,
    Map<String, dynamic>? additionalSettings,
  }) {
    return UserSettings(
      siliconflowApiKey: siliconflowApiKey ?? this.siliconflowApiKey,
      siliconflowModel: siliconflowModel ?? this.siliconflowModel,
      maxTokens: maxTokens ?? this.maxTokens,
      temperature: temperature ?? this.temperature,
      topP: topP ?? this.topP,
      topK: topK ?? this.topK,
      frequencyPenalty: frequencyPenalty ?? this.frequencyPenalty,
      darkMode: darkMode ?? this.darkMode,
      editorTheme: editorTheme ?? this.editorTheme,
      additionalSettings: additionalSettings ?? this.additionalSettings,
    );
  }
}

/// Service to manage user settings
class UserSettingsService {
  static const String _fileName = 'user_settings.json';
  static UserSettings? _cachedSettings;

  /// Get the path to the settings file
  static Future<String> get _settingsFilePath async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$_fileName';
  }

  /// Load user settings from file
  static Future<UserSettings> loadSettings() async {
    if (_cachedSettings != null) {
      return _cachedSettings!;
    }

    try {
      final filePath = await _settingsFilePath;
      final file = File(filePath);

      if (await file.exists()) {
        final jsonString = await file.readAsString();
        final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
        _cachedSettings = UserSettings.fromJson(jsonMap);
        return _cachedSettings!;
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    }

    // Return default settings if loading fails
    _cachedSettings = UserSettings();
    return _cachedSettings!;
  }

  /// Save user settings to file
  static Future<bool> saveSettings(UserSettings settings) async {
    try {
      final filePath = await _settingsFilePath;
      final file = File(filePath);

      final jsonString = jsonEncode(settings.toJson());
      await file.writeAsString(jsonString);

      // Store previous model to determine if it changed
      String? previousModel = _cachedSettings?.siliconflowModel;
      
      _cachedSettings = settings;
      
      // Fire event if model has changed
      if (previousModel != settings.siliconflowModel) {
        debugPrint('Model changed from $previousModel to ${settings.siliconflowModel}, firing event');
        EventBus().fireSettingsEvent(SettingsUpdatedEvent(
          modelName: settings.siliconflowModel,
        ));
      }
      
      return true;
    } catch (e) {
      debugPrint('Error saving settings: $e');
      return false;
    }
  }

  /// Update specific settings and save to file
  static Future<bool> updateSettings(
    UserSettings Function(UserSettings) updateFunction,
  ) async {
    final currentSettings = await loadSettings();
    final updatedSettings = updateFunction(currentSettings);
    return saveSettings(updatedSettings);
  }
}
