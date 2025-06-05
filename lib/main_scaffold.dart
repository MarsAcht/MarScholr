import 'package:flutter/material.dart';
import 'pages/project_page.dart';
import 'pages/setting_page.dart';
import 'pages/chat_page.dart';
import 'widgets/vscode_tab_bar.dart';
import 'services/chat_history_service.dart';

// Tab types
enum TabType { projects, chatMenu, settings, chat }

class AppTab {
  final String id;
  final String title;
  final IconData icon;
  final TabType type;
  final bool removable;
  final Widget content;
  final String? chatId;

  AppTab({
    required this.id,
    required this.title,
    required this.icon,
    required this.type,
    required this.removable,
    required this.content,
    this.chatId,
  });
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  static MainScaffoldState? of(BuildContext context) {
    return context.findAncestorStateOfType<MainScaffoldState>();
  }

  @override
  State<MainScaffold> createState() => MainScaffoldState();
}

class MainScaffoldState extends State<MainScaffold> {
  List<AppTab> _tabs = [];
  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _initializeTabs();
  }

  void _initializeTabs() {
    _tabs = [
      AppTab(
        id: 'projects',
        title: 'Projects',
        icon: Icons.folder,
        type: TabType.projects,
        removable: false,
        content: const ProjectPage(key: ValueKey('projects-page')),
      ),
      AppTab(
        id: 'chat-menu',
        title: 'Chat',
        icon: Icons.chat,
        type: TabType.chatMenu,
        removable: false,
        content: const ChatMenuPage(key: ValueKey('chat-menu-page')),
      ),
      AppTab(
        id: 'settings',
        title: 'Settings',
        icon: Icons.settings,
        type: TabType.settings,
        removable: false,
        content: const SettingPage(key: ValueKey('settings-page')),
      ),
    ];
  }

  // Open a new chat tab
  void openChatTab(String chatId, String chatTitle) {
    // Check if chat tab already exists
    final existingIndex = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (existingIndex != -1) {
      setState(() {
        _activeTabIndex = existingIndex;
      });
      return;
    }

    // Create new chat tab with unique key to maintain state
    final newTab = AppTab(
      id: 'chat-$chatId',
      title: chatTitle.length > 20 ? '${chatTitle.substring(0, 20)}...' : chatTitle,
      icon: Icons.chat_bubble,
      type: TabType.chat,
      removable: true,
      content: ChatPage(
        key: ValueKey('chat-$chatId'), // Unique key to maintain state
        chatId: chatId, 
        chatTitle: chatTitle,
      ),
      chatId: chatId,
    );

    setState(() {
      _tabs.add(newTab);
      _activeTabIndex = _tabs.length - 1;
    });
  }

  // Close a tab
  void closeTab(int index) {
    if (index < 0 || index >= _tabs.length || !_tabs[index].removable) {
      return;
    }

    setState(() {
      _tabs.removeAt(index);
      if (_activeTabIndex >= _tabs.length) {
        _activeTabIndex = _tabs.length - 1;
      } else if (_activeTabIndex >= index && _activeTabIndex > 0) {
        _activeTabIndex--;
      }
    });
  }

  // Navigate to specific tab
  void navigateTo(int index) {
    if (index >= 0 && index < _tabs.length) {
      setState(() {
        _activeTabIndex = index;
      });
    }
  }

  // Update chat title
  void updateChatTitle(String chatId, String newTitle) {
    final index = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (index != -1) {
      setState(() {
        final shortTitle = newTitle.length > 20 ? '${newTitle.substring(0, 20)}...' : newTitle;
        _tabs[index] = AppTab(
          id: _tabs[index].id,
          title: shortTitle,
          icon: _tabs[index].icon,
          type: _tabs[index].type,
          removable: _tabs[index].removable,
          content: ChatPage(
            key: ValueKey('chat-$chatId'), // Preserve state with same key
            chatId: chatId, 
            chatTitle: newTitle,
          ),
          chatId: chatId,
        );
      });
    }
  }

  // Close chat tab by chatId
  void closeChatTab(String chatId) {
    final index = _tabs.indexWhere((tab) => tab.chatId == chatId);
    if (index != -1) {
      closeTab(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // VSCode-like tab bar
          VSCodeTabBar(
            tabs: _tabs,
            activeIndex: _activeTabIndex,
            onTabSelected: (index) {
              setState(() {
                _activeTabIndex = index;
              });
            },
            onTabClosed: closeTab,
          ),
          // Content area
          Expanded(
            child: IndexedStack(
              index: _activeTabIndex < _tabs.length ? _activeTabIndex : 0,
              children: _tabs.isNotEmpty 
                  ? _tabs.map((tab) => tab.content).toList()
                  : [const Center(child: Text('No tabs available'))],
            ),
          ),
        ],
      ),
    );
  }
}

// Chat Menu Page - shows list of chat histories
class ChatMenuPage extends StatefulWidget {
  const ChatMenuPage({super.key});

  @override
  State<ChatMenuPage> createState() => _ChatMenuPageState();
}

class _ChatMenuPageState extends State<ChatMenuPage> {
  final ValueNotifier<int> _refreshTrigger = ValueNotifier<int>(0);

  @override
  void dispose() {
    _refreshTrigger.dispose();
    super.dispose();
  }

  void _refreshChatHistories() {
    _refreshTrigger.value++;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 0.5,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.chat,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Chat Histories',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _refreshChatHistories,
                  tooltip: 'Refresh',
                  iconSize: 20,
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _createNewChat(),
                  tooltip: 'New Chat',
                  iconSize: 20,
                ),
              ],
            ),
          ),
          // Chat histories list
          Expanded(
            child: _buildChatHistoriesList(),
          ),
        ],
      ),
    );
  }

  Widget _buildChatHistoriesList() {
    return ValueListenableBuilder<int>(
      valueListenable: _refreshTrigger,
      builder: (context, _, __) {
        return FutureBuilder(
          future: _loadChatHistories(),
          builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final chatHistories = snapshot.data ?? <Map<String, String>>[];

        if (chatHistories.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 16),
                Text(
                  'No chat histories yet',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Click the + button to start a new chat',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: chatHistories.length,
          itemBuilder: (context, index) {
            final chat = chatHistories[index];
            return _buildChatHistoryItem(chat);
          },
        );
          },
        );
      },
    );
  }

  Widget _buildChatHistoryItem(Map<String, String> chat) {
    return Card(
      margin: const EdgeInsets.all(4),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => _openChat(chat['id']!, chat['title']!),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Chat icon
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
                child: Icon(
                  Icons.chat_bubble,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 16),
              // Chat content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat['title'] ?? 'Untitled Chat',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      chat['lastMessage'] ?? 'No messages',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Date and actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    chat['date'] ?? '',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        iconSize: 16,
                        onPressed: () => _showRenameChatDialog(chat),
                        tooltip: 'Rename chat',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        iconSize: 16,
                        onPressed: () => _showDeleteChatDialog(chat),
                        tooltip: 'Delete chat',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRenameChatDialog(Map<String, String> chat) {
    final TextEditingController controller = TextEditingController(text: chat['title']);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Chat'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Chat Title',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _renameChat(chat['id']!, controller.text);
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _showDeleteChatDialog(Map<String, String> chat) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Chat'),
        content: Text('Are you sure you want to delete "${chat['title']}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteChat(chat['id']!);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _renameChat(String chatId, String newTitle) async {
    try {
      final chatHistory = await ChatHistoryService.loadChatHistory(chatId);
      if (chatHistory != null) {
        // Update the chat title using copyWith method
        final updatedChat = chatHistory.copyWith(
          title: newTitle,
          lastModified: DateTime.now(),
        );
        await ChatHistoryService.saveChatHistory(updatedChat);
        _refreshChatHistories();
        
        // Update the tab title if this chat is open
        if (mounted) {
          final scaffoldState = MainScaffold.of(context);
          scaffoldState?.updateChatTitle(chatId, newTitle);
        }
      }
    } catch (e) {
      debugPrint('Error renaming chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to rename chat: $e')),
        );
      }
    }
  }

  Future<void> _deleteChat(String chatId) async {
    try {
      await ChatHistoryService.deleteChatHistory(chatId);
      _refreshChatHistories();
      
      // Close the tab if this chat is open
      if (mounted) {
        final scaffoldState = MainScaffold.of(context);
        scaffoldState?.closeChatTab(chatId);
      }
    } catch (e) {
      debugPrint('Error deleting chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete chat: $e')),
        );
      }
    }
  }

  void _openChat(String chatId, String chatTitle) {
    final scaffoldState = MainScaffold.of(context);
    scaffoldState?.openChatTab(chatId, chatTitle);
  }

  void _createNewChat() {
    final chatId = DateTime.now().millisecondsSinceEpoch.toString();
    final chatTitle = 'New Chat';
    _openChat(chatId, chatTitle);
  }

  Future<List<Map<String, String>>> _loadChatHistories() async {
    try {
      final chatHistories = await ChatHistoryService.getChatHistories();
      return chatHistories.map((chat) {
        final lastMessage = chat.messages.isNotEmpty 
            ? chat.messages.last.text 
            : 'No messages';
        final formattedDate = _formatDate(chat.lastModified);
        
        return {
          'id': chat.id,
          'title': chat.title,
          'lastMessage': lastMessage,
          'date': formattedDate,
        };
      }).toList();
    } catch (e) {
      debugPrint('Error loading chat histories: $e');
      return [];
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} minutes ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
