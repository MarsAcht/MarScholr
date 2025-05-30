import 'package:flutter/material.dart';
import 'dart:async';
import '../main_scaffold.dart';
import '../services/chat_history_service.dart';
import '../models/chat_history.dart';
import '../services/event_bus.dart';

class Sidebar extends StatefulWidget {
  final int selectedIndex;
  final double sidebarWidth;

  const Sidebar({
    super.key,
    required this.selectedIndex,
    required this.sidebarWidth,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  List<ChatHistoryEntry> _chatHistories = [];
  bool _isLoadingChats = false;
  StreamSubscription<ChatEvent>? _chatEventSubscription;

  @override
  void initState() {
    super.initState();
    _loadChatHistories();
    _chatEventSubscription = EventBus().chatEvents.listen((event) {
      if (event is ChatUpdatedEvent) _loadChatHistories();
    });
  }

  @override
  void dispose() {
    _chatEventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadChatHistories() async {
    if (_isLoadingChats) return;

    setState(() => _isLoadingChats = true);

    try {
      final histories = await ChatHistoryService.getChatHistories();
      setState(() => _chatHistories = histories);
    } catch (e) {
      debugPrint('Error loading chat histories: $e');
    } finally {
      setState(() => _isLoadingChats = false);
    }
  }

  Future<void> _createNewChat() async {
    try {
      final newChat = await ChatHistoryService.createNewChat(title: 'New Chat');
      await _loadChatHistories();
      if (mounted) {
        MainScaffold.of(context)?.navigateToChat(newChat.id, newChat.title);
      }
    } catch (e) {
      debugPrint('Error creating new chat: $e');
    }
  }

  Future<void> _deleteChat(ChatHistoryEntry chat) async {
    try {
      await ChatHistoryService.deleteChatHistory(chat.id);
      await _loadChatHistories();
      if (mounted) {
        MainScaffold.of(context)?.resetToHomePage();
      }
    } catch (e) {
      debugPrint('Error deleting chat: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      child: Container(
        width: widget.sidebarWidth,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(right: BorderSide(color: theme.dividerColor)),
        ),
        child: Column(
          children: [
            _buildHeader(theme),
            const Divider(height: 1),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: _buildScrollableContent(theme)),
                  _buildSettingsButton(theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(Icons.school, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Text(
            'MarScholar',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableContent(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // const SizedBox(height: 8),
          _buildNavigationButtons(theme),
          const SizedBox(height: 4),
          _buildChatHistorySection(theme),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Expanded(child: _buildNavButton(Icons.home, 'Home', 0)),
          const SizedBox(width: 8),
          Expanded(child: _buildNavButton(Icons.folder, 'Projects', 1)),
        ],
      ),
    );
  }

  Widget _buildChatHistorySection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildChatHistoryHeader(theme),
        if (_isLoadingChats) _buildLoadingIndicator(theme),
        if (!_isLoadingChats && _chatHistories.isEmpty) _buildEmptyState(theme),
        if (!_isLoadingChats && _chatHistories.isNotEmpty)
          ..._chatHistories.map(_buildChatItem),
      ],
    );
  }

  Widget _buildChatHistoryHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      child: Row(
        children: [
          Icon(Icons.chat, color: theme.colorScheme.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            'Chat History',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: Icon(Icons.add, color: theme.colorScheme.primary, size: 20),
            onPressed: _createNewChat,
            tooltip: 'New Chat',
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator(ThemeData theme) {
    return SizedBox(
      height: 100,
      child: Center(
        child: CircularProgressIndicator(color: theme.colorScheme.primary),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(
            Icons.chat_bubble_outline,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            size: 32,
          ),
          const SizedBox(height: 12),
          Text(
            'No chat history',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Start a new conversation to see your chat history here.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _createNewChat,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Start New Chat'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsButton(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: double.infinity,
        child: _buildNavButton(Icons.settings, 'Settings', 2),
      ),
    );
  }

  Widget _buildNavButton(IconData icon, String label, int index) {
    final theme = Theme.of(context);
    final isSelected = widget.selectedIndex == index;

    return ElevatedButton(
      onPressed: () => MainScaffold.of(context)?.navigateTo(index),
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isSelected
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHighest,
        foregroundColor:
            isSelected
                ? theme.colorScheme.onPrimaryContainer
                : theme.colorScheme.onSurface,
        elevation: isSelected ? 2 : 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 20,
            color:
                isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color:
                  isSelected
                      ? theme.colorScheme.onPrimaryContainer
                      : theme.colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildChatItem(ChatHistoryEntry chat) {
    final theme = Theme.of(context);
    final hasMessages = chat.messages.isNotEmpty;

    return ListTile(
      leading: Icon(
        hasMessages ? Icons.chat : Icons.chat_bubble_outline,
        color: theme.colorScheme.primary.withValues(alpha: 0.8),
        size: 20,
      ),
      title: Text(
        chat.title,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        hasMessages
            ? '${chat.messages.length} messages • ${_formatDate(chat.lastModified)}'
            : 'Empty chat • ${_formatDate(chat.createdAt)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: PopupMenuButton<String>(
        icon: Icon(
          Icons.more_vert,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          size: 16,
        ),
        onSelected: (value) {
          if (value == 'delete') _showDeleteConfirmation(chat);
        },
        itemBuilder:
            (context) => [
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete,
                      color: theme.colorScheme.error,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Delete',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ),
              ),
            ],
      ),
      onTap:
          () => MainScaffold.of(context)?.navigateToChat(chat.id, chat.title),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      hoverColor: theme.colorScheme.primary.withValues(alpha: 0.05),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) return 'Today';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showDeleteConfirmation(ChatHistoryEntry chat) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Delete Chat'),
            content: Text(
              'Are you sure you want to delete "${chat.title}"? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _deleteChat(chat);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
  }
}
