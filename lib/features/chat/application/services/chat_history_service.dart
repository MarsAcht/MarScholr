import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/features/chat/presentation/widgets/chat_widget.dart';
import 'package:app/features/chat/domain/models/chat_history.dart';
import 'package:app/core/services/event_bus.dart';

// Using the ChatHistoryEntry model from models/chat_history.dart

/// Service for managing chat history
class ChatHistoryService {
  static const String _chatHistoryDirectory = 'chat_history';
  
  /// Get the directory for storing chat history files
  static Future<Directory> _getChatHistoryDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final chatDir = Directory('${appDir.path}/$_chatHistoryDirectory');
    
    if (!await chatDir.exists()) {
      await chatDir.create(recursive: true);
    }
    
    // Clean up old index file
    await _cleanupOldFiles(chatDir);
    
    return chatDir;
  }
  
  /// Clean up old format files
  static Future<void> _cleanupOldFiles(Directory chatDir) async {
    try {
      // Delete the old index file if it exists
      final oldIndexFile = File('${chatDir.path}/chat_index.json');
      if (await oldIndexFile.exists()) {
        debugPrint('Deleting old chat index file: ${oldIndexFile.path}');
        await oldIndexFile.delete();
      }
    } catch (e) {
      debugPrint('Error cleaning up old files: $e');
    }
  }
  

  
  /// Get the path to a specific chat history file
  static Future<String> _getChatHistoryPath(String chatId) async {
    final chatDir = await _getChatHistoryDirectory();
    return '${chatDir.path}/$chatId.json';
  }
  
  /// Create a new chat history
  static Future<ChatHistoryEntry> createNewChat({String? title}) async {
    // Create a new chat entry with empty messages
    final chatHistory = ChatHistoryEntry.create(title: title);
    
    // Save the chat entry to storage
    await saveChatHistory(chatHistory);
    
    return chatHistory;
  }
  
  /// Get all chat histories
  static Future<List<ChatHistoryEntry>> getChatHistories() async {
    try {
      final chatDir = await _getChatHistoryDirectory();
      final List<ChatHistoryEntry> histories = [];
      
      // List all files in the directory
      final dir = Directory(chatDir.path);
      if (await dir.exists()) {
        final files = await dir.list().where((entity) => 
            entity is File && 
            entity.path.endsWith('.json') &&
            !entity.path.endsWith('chat_index.json') // Skip the old index file
        ).toList();
        
        // Load each chat history file
        for (final file in files) {
          try {
            final content = await File(file.path).readAsString();
            final dynamic jsonData = jsonDecode(content);
            
            // Handle old format (list of messages)
            if (jsonData is List) {
              debugPrint('Converting old format file to new format: ${file.path}');
              // Extract filename for logging purposes only
              debugPrint('Converting file: ${file.path.split('/').last}');
              
              // Convert old format messages to ChatHistoryEntry
              final List<ChatMessage> messages = jsonData.map((msgJson) => ChatMessage(
                text: msgJson['text'] ?? '',
                isUser: msgJson['isUser'] ?? true,
                timestamp: msgJson['timestamp'] != null ? 
                  DateTime.parse(msgJson['timestamp']) : DateTime.now(),
              )).toList();
              
              // Create a new ChatHistoryEntry with the old messages
              final newHistory = ChatHistoryEntry.create(
                messages: messages,
              );
              
              // Save in new format
              await saveChatHistory(newHistory);
              histories.add(newHistory);
            } 
            // Handle new format (ChatHistoryEntry)
            else if (jsonData is Map<String, dynamic>) {
              final history = ChatHistoryEntry.fromJson(jsonData);
              histories.add(history);
            }
          } catch (e) {
            debugPrint('Error loading chat history file ${file.path}: $e');
          }
        }
        
        // Sort by last modified (newest first)
        histories.sort((a, b) => b.lastModified.compareTo(a.lastModified));
      }
      
      return histories;
    } catch (e) {
      debugPrint('Error loading chat histories: $e');
      return [];
    }
  }
  

  
  /// Delete a chat history
  static Future<void> deleteChatHistory(String chatId) async {
    try {
      // Delete the chat history file
      final chatPath = await _getChatHistoryPath(chatId);
      final chatFile = File(chatPath);
      
      if (await chatFile.exists()) {
        await chatFile.delete();
      }
    } catch (e) {
      debugPrint('Error deleting chat history: $e');
    }
  }
  
  /// Load a specific chat history
  static Future<ChatHistoryEntry?> loadChatHistory(String chatId) async {
    try {
      final chatPath = await _getChatHistoryPath(chatId);
      final chatFile = File(chatPath);
      
      debugPrint('Trying to load chat history from: $chatPath');
      
      if (!await chatFile.exists()) {
        debugPrint('Chat history file does not exist: $chatPath');
        return null;
      }
      
      debugPrint('Found chat history file, reading contents');
      final String content = await chatFile.readAsString();
      final dynamic jsonData = jsonDecode(content);
      
      // Handle old format (list of messages)
      if (jsonData is List) {
        debugPrint('Converting old format file to new format during load: $chatPath');
        
        // Convert old format messages to ChatHistoryEntry
        final List<ChatMessage> messages = jsonData.map((msgJson) => ChatMessage(
          text: msgJson['text'] ?? '',
          isUser: msgJson['isUser'] ?? true,
          timestamp: msgJson['timestamp'] != null ? 
            DateTime.parse(msgJson['timestamp']) : DateTime.now(),
        )).toList();
        
        debugPrint('Converted ${messages.length} messages from old format');
        
        // Create a new ChatHistoryEntry with the old messages
        final newHistory = ChatHistoryEntry(
          id: chatId,
          title: 'Converted Chat',
          createdAt: DateTime.now(),
          lastModified: DateTime.now(),
          messages: messages,
        );
        
        // Save in new format for future use
        await saveChatHistory(newHistory);
        debugPrint('Saved converted chat history in new format');
        return newHistory;
      }
      // Handle new format (ChatHistoryEntry)
      else if (jsonData is Map<String, dynamic>) {
        debugPrint('Found chat history in new format, parsing...');
        final history = ChatHistoryEntry.fromJson(jsonData);
        debugPrint('Successfully loaded chat history with ${history.messages.length} messages');
        return history;
      }
      
      debugPrint('Unknown chat history format in file: $chatPath');
      return null;
    } catch (e) {
      debugPrint('Error loading chat history for $chatId: $e');
      return null;
    }
  }
  
  /// Save a chat history entry to a file
  static Future<void> saveChatHistory(ChatHistoryEntry chatHistory) async {
    try {
      debugPrint('Saving chat history with ID: ${chatHistory.id}, containing ${chatHistory.messages.length} messages');
      
      final chatPath = await _getChatHistoryPath(chatHistory.id);
      final chatFile = File(chatPath);
      
      // Convert to JSON and save
      final json = chatHistory.toJson();
      final jsonString = jsonEncode(json);
      debugPrint('JSON size: ${jsonString.length} bytes');
      
      await chatFile.writeAsString(jsonString);
      debugPrint('Successfully saved chat history to: $chatPath');
      
      // Verify the file was written
      final exists = await chatFile.exists();
      final fileSize = exists ? await chatFile.length() : 0;
      debugPrint('Verified file exists: $exists, size: $fileSize bytes');
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }
  
  /// Update a chat history with new messages
  static Future<ChatHistoryEntry> updateChatWithMessages(String chatId, List<ChatMessage> messages) async {
    try {
      debugPrint('Updating chat $chatId with ${messages.length} messages');
      
      // Load the existing chat history
      final chatHistory = await loadChatHistory(chatId);
      if (chatHistory == null) {
        // Create a new one if it doesn't exist
        debugPrint('No existing chat history found for $chatId, creating new one');
        // Create a new chat history with the specified ID
        final newChat = ChatHistoryEntry.create(id: chatId, messages: messages);
        await saveChatHistory(newChat);
        debugPrint('Created and saved new chat history with ${messages.length} messages');
        return newChat;
      }
      
      debugPrint('Found existing chat history for $chatId with ${chatHistory.messages.length} messages, updating');
      
      // Check if we need to update messages
      if (messages.isEmpty && chatHistory.messages.isNotEmpty) {
        debugPrint('WARNING: Trying to update chat with empty messages when history has ${chatHistory.messages.length} messages');
        // Return existing history without changing anything
        return chatHistory;
      }
      
      final now = DateTime.now();
      ChatHistoryEntry updatedHistory = chatHistory.copyWith(
        messages: messages,
        lastModified: now,
      );
      
      debugPrint('Updated chat history now has ${updatedHistory.messages.length} messages');
      
      // Update title if it's a default title and we have messages
      if (chatHistory.title.startsWith('Chat ') && 
          messages.isNotEmpty && 
          messages[0].isUser) {
        // Use the first few words of the first user message as the title
        final firstMessage = messages[0].text;
        final words = firstMessage.split(' ');
        final titleWords = words.take(4).join(' ');
        final title = titleWords.length < firstMessage.length 
            ? '$titleWords...' 
            : titleWords;
        
        updatedHistory = updatedHistory.copyWith(title: title);
        debugPrint('Updated chat title to: $title');
        
        // Fire event to notify other components (like TabContainer) about the title change
        EventBus().fireChatEvent(ChatTitleUpdatedEvent(
          chatId: chatId,
          newTitle: title,
        ));
        debugPrint('🔄 Fired ChatTitleUpdatedEvent for chatId: $chatId, newTitle: $title');
      }
      
      // Save the updated history
      await saveChatHistory(updatedHistory);
      debugPrint('Successfully saved updated chat history for $chatId');
      return updatedHistory;
    } catch (e) {
      debugPrint('Error updating chat with messages: $e');
      // Return a new chat with the messages as fallback
      final newChat = ChatHistoryEntry.create(id: chatId, messages: messages);
      await saveChatHistory(newChat);
      debugPrint('Created fallback chat history after error');
      return newChat;
    }
  }
  

}
