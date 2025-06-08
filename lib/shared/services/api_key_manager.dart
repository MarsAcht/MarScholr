import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

/// Service to securely manage API keys
class ApiKeyManager {
  static const String _silliconflowKeyPref = 'siliconflow_api_key';
  
  /// Save the Siliconflow API key
  static Future<bool> saveSiliconflowApiKey(String apiKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_silliconflowKeyPref, apiKey);
    } catch (e) {
      debugPrint('Error saving API key: $e');
      return false;
    }
  }
  
  /// Get the saved Siliconflow API key
  static Future<String?> getSiliconflowApiKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_silliconflowKeyPref);
    } catch (e) {
      debugPrint('Error retrieving API key: $e');
      return null;
    }
  }
  
  /// Check if a Siliconflow API key is saved
  static Future<bool> hasSiliconflowApiKey() async {
    final key = await getSiliconflowApiKey();
    return key != null && key.isNotEmpty;
  }
  
  /// Remove the saved Siliconflow API key
  static Future<bool> removeSiliconflowApiKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(_silliconflowKeyPref);
    } catch (e) {
      debugPrint('Error removing API key: $e');
      return false;
    }
  }
}
