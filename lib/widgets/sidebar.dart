import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:async';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';
import '../services/chat_history_service.dart';
import '../services/event_bus.dart';
import '../models/chat_history.dart';

class AppSidebar extends StatefulWidget {
  final int? selectedIndex;
  final double sidebarWidth;

  const AppSidebar({super.key, this.selectedIndex, this.sidebarWidth = 200});

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  int _selectedChatIndex = -1; // -1 means no selection
  String? _selectedChatId;
  
  // This will be true when we're on the chat page (index 3)
  bool _isOnChatPage(int index) => index == 3;

  // Chat history list
  List<ChatHistoryEntry> _chatHistories = [];
  // Subscription to chat events
  StreamSubscription? _chatEventSubscription;

  @override
  void initState() {
    super.initState();
    _loadChatHistories();
    
    // Listen for chat updated events
    _chatEventSubscription = EventBus().chatEvents.listen((event) {
      if (event is ChatUpdatedEvent) {
        debugPrint('AppSidebar received ChatUpdatedEvent: ${event.chatId} with ${event.messageCount} messages');
        _loadChatHistories();
      }
    });
  }
  
  @override
  void dispose() {
    // Cancel the event subscription when disposing
    _chatEventSubscription?.cancel();
    super.dispose();
  }
  
  // Load chat histories from storage
  Future<void> _loadChatHistories() async {
    final histories = await ChatHistoryService.getChatHistories();
    
    // Debug output of chat histories
    debugPrint('Loading ${histories.length} chat histories');
    
    setState(() {
      _chatHistories = histories;
      _debugPrintHistoryCounts();
      
      // If we have a selected chat ID, find its index
      if (_selectedChatId != null) {
        _selectedChatIndex = _chatHistories.indexWhere((chat) => chat.id == _selectedChatId);
        if (_selectedChatIndex == -1 && _chatHistories.isNotEmpty) {
          _selectedChatIndex = 0;
          _selectedChatId = _chatHistories[0].id;
        }
      } else if (_chatHistories.isNotEmpty && _selectedChatIndex == -1) {
        _selectedChatIndex = 0;
        _selectedChatId = _chatHistories[0].id;
      }
    });
  }

  // Add a new chat to the list
  void _addNewChat() async {
    // Create a controller for the text field
    final TextEditingController textController = TextEditingController();
    
    // Show confirmation dialog to get chat name
    final String? chatName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          'New Chat',
          style: TextStyle(color: AppTheme.text),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Enter a name for this chat:',
              style: TextStyle(color: AppTheme.text.withOpacity(0.8)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: textController,
              autofocus: true,
              style: TextStyle(color: AppTheme.text),
              decoration: InputDecoration(
                hintText: 'New Chat',
                hintStyle: TextStyle(color: AppTheme.text.withOpacity(0.5)),
                border: OutlineInputBorder(),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.text.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: AppTheme.accent),
                ),
                filled: true,
                fillColor: AppTheme.background.withOpacity(0.3),
              ),
              onSubmitted: (value) {
                Navigator.of(context).pop(value.isEmpty ? 'New Chat' : value);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.text.withOpacity(0.7),
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = textController.text;
              Navigator.of(context).pop(value.isEmpty ? 'New Chat' : value);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    
    // If user cancelled, return
    if (chatName == null) {
      return;
    }
    
    // Create the new chat with the provided name or default
    final newChat = await ChatHistoryService.createNewChat(
      title: chatName.isEmpty ? 'New Chat' : chatName,
    );
    
    setState(() {
      _chatHistories.insert(0, newChat); // Add to the beginning of the list
      _selectedChatIndex = 0;
      _selectedChatId = newChat.id;
    });
    
    // Navigate to the chat page with the new chat
    final MainScaffoldState? scaffoldState = MainScaffold.of(context);
    if (scaffoldState != null) {
      scaffoldState.navigateTo(3, chatId: newChat.id, chatTitle: newChat.title);
    }
  }

  // Delete the selected chat
  void _deleteSelectedChat() async {
    if (_selectedChatIndex >= 0 && _selectedChatIndex < _chatHistories.length) {
      final chatToDelete = _chatHistories[_selectedChatIndex];
      
      // Show confirmation dialog
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Chat'),
          content: Text('Are you sure you want to delete "${chatToDelete.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      
      if (confirm == true) {
        // Delete the chat history
        await ChatHistoryService.deleteChatHistory(chatToDelete.id);
        
        setState(() {
          _chatHistories.removeAt(_selectedChatIndex);
          // Reset selection if we removed the last item
          if (_selectedChatIndex >= _chatHistories.length) {
            _selectedChatIndex = _chatHistories.isEmpty ? -1 : _chatHistories.length - 1;
          }
          
          if (_selectedChatIndex >= 0) {
            _selectedChatId = _chatHistories[_selectedChatIndex].id;
            
            // Navigate to the newly selected chat
            final MainScaffoldState? scaffoldState = MainScaffold.of(context);
            if (scaffoldState != null) {
              scaffoldState.navigateToChat(
                _chatHistories[_selectedChatIndex].id,
                _chatHistories[_selectedChatIndex].title
              );
            }
          } else {
            _selectedChatId = null;
            
            // If no chats left, navigate to an empty chat
            final MainScaffoldState? scaffoldState = MainScaffold.of(context);
            if (scaffoldState != null) {
              scaffoldState.navigateToChat('', 'Chat');
            }
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final MainScaffoldState? scaffoldState = MainScaffold.of(context);
    final int currentIndex = widget.selectedIndex ?? 0;

    const double iconSize = 30;
    final double tileWidth = widget.sidebarWidth - 30;
    final double sidebarBgAlpha = 0.6;
    final sidebarBgGradientColor =
        AppTheme.backgroundGradient
            .map((color) => color.withValues(alpha: sidebarBgAlpha))
            .toList();

    final double avatarHeight = 76;

    return Container(
      width: widget.sidebarWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: sidebarBgGradientColor,
          stops: const [0.3, 1.0],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(
            _calculateNavigationMenuHeight(context, avatarHeight),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _buildNavigationMenu(
              context,
              currentIndex,
              tileWidth,
              iconSize,
              scaffoldState,
              avatarHeight,
            ),
          ),
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                SizedBox(
                  height:
                      _calculateNavigationMenuHeight(context, avatarHeight) +
                      MediaQuery.of(context).viewPadding.top,
                ),
                _buildProfileSection(context),
                const SizedBox(height: 8),
                _buildButtonList(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Calculate the height needed for the navigation menu
  double _calculateNavigationMenuHeight(
    BuildContext context,
    double avatarHeight,
  ) {
    // Base padding (vertical padding in _buildNavigationMenu)
    double basePadding = 24.0; // 12.0 top + 12.0 bottom

    // Height for each button (44.0 height + 8.0 vertical margin)
    double buttonHeight = 52.0;

    // We have 2 buttons in the navigation menu
    int buttonCount = 2;

    // Calculate total height
    return basePadding + (buttonHeight * buttonCount) + avatarHeight;
  }

  // Build the avatar section
  Widget _buildAvatar(double logoHeight) {
    return Container(child: ProfileCard());
  }

  // Build a list of sidebar buttons (Chat History etc.)
  Widget _buildButtonList(BuildContext context) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Chat History',
                  style: TextStyle(
                    color: AppTheme.text.withOpacity(0.8),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Row(
                  children: [
                    // New chat button
                    GestureDetector(
                      onTap: _addNewChat,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Icons.add,
                          size: 18,
                          color: AppTheme.text.withOpacity(0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Delete chat button
                    GestureDetector(
                      onTap:
                          _selectedChatIndex >= 0 ? _deleteSelectedChat : null,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color:
                              _selectedChatIndex >= 0
                                  ? AppTheme.text.withOpacity(0.7)
                                  : AppTheme.text.withOpacity(
                                    0.3,
                                  ), // Disabled color
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white24),
          const SizedBox(height: 4),
          ..._chatHistories.asMap().entries.map((entry) {
            final int index = entry.key;
            final ChatHistoryEntry chat = entry.value;
            return _buildSidebarButton(
              context: context,
              icon: Icons.chat_outlined,
              label: chat.title,
              subtitle: '${chat.messages.length} messages · ${_formatDate(chat.lastModified)}',
              onTap: () {
                setState(() {
                  _selectedChatIndex = index;
                  _selectedChatId = chat.id;
                });
                // Navigate to the chat page
                final MainScaffoldState? scaffoldState = MainScaffold.of(context);
                if (scaffoldState != null) {
                  // This will set the selected index in MainScaffold to 3 (chat page)
                  scaffoldState.navigateToChat(
                    chat.id,
                    chat.title,
                  );
                }
              },
              isSelected: _selectedChatIndex == index,
            );
          }).toList(),
        ],
      ),
    );
  }

  // Debug method to print chat history counts
  void _debugPrintHistoryCounts() {
    debugPrint('===== CHAT HISTORIES =====');
    for (var i = 0; i < _chatHistories.length; i++) {
      final chat = _chatHistories[i];
      debugPrint('Chat $i: "${chat.title}" - ${chat.messages.length} messages');
    }
    debugPrint('========================');
  }
  
  // Format date for display in chat history
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      // Today - show time
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      // Yesterday
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      // Within a week
      final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return weekdays[date.weekday - 1];
    } else {
      // Older
      return '${date.day}/${date.month}/${date.year}';
    }
  }
  
  // Build a single sidebar button
  Widget _buildSidebarButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isSelected = false,
    String? subtitle,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: _getButtonDecoration(context, isSelected),
        child: Row(
          children: [
            Icon(icon, size: 20, color: _getActiveColor(context, isSelected)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: _getActiveColor(context, isSelected),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[  
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppTheme.textSecondary.withOpacity(0.7),
                        fontSize: 11,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    return GlassContainer(
      child: Column(
        children: [
          // Quick action button
          ActionButton(
            icon: Icons.add_circle_outline,
            label: 'New Project',
            onTap: () {},
          ),

          // Status cards
          const StatusCard(
            title: 'Status: Online',
            progress: 0.7,
            subtitle: '4 active projects',
          ),

          const StatusCard(
            title: 'Status: Syncronized',
            progress: 0.1,
            subtitle: '1.2GB Cloud Storage Used',
          ),

          const StatusCard(
            title: 'Connected AI: DeepSeek R1',
            progress: 0.8,
            subtitle: '400/500 Queries Used',
          ),
        ],
      ),
    );
  }

  // Common container decoration
  BoxDecoration _getContainerDecoration({BorderRadius? borderRadius}) {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: borderRadius ?? BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
    );
  }

  // Common text/icon color
  Color _getActiveColor(BuildContext context, bool isSelected) {
    return isSelected
        ? Colors.black.withOpacity(0.7)
        : AppTheme.text.withOpacity(0.7);
  }

  // Common decoration for navigation buttons
  BoxDecoration _getButtonDecoration(
    BuildContext context,
    bool isSelected, {
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color:
          isSelected ? Colors.white.withValues(alpha: 0.8) : Colors.transparent,
      borderRadius: borderRadius ?? BorderRadius.circular(12),
    );
  }

  Widget _buildNavigationMenu(
    BuildContext context,
    int currentIndex,
    double tileWidth,
    double iconSize,
    MainScaffoldState? scaffoldState,
    double logoHeight,
  ) {
    // Custom border radius that only rounds the bottom corners
    const BorderRadius customBorderRadius = BorderRadius.only(
      bottomLeft: Radius.circular(20),
      bottomRight: Radius.circular(20),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      child: ClipRRect(
        borderRadius: customBorderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: customBorderRadius,
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 0),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildAvatar(logoHeight),

                _buildSplitNavigationButton(
                  context: context,
                  currentIndex: currentIndex,
                  tileWidth: tileWidth,
                  iconSize: iconSize,
                  scaffoldState: scaffoldState,
                ),

                _buildProjectsButton(
                  context: context,
                  currentIndex: currentIndex,
                  tileWidth: tileWidth,
                  iconSize: iconSize,
                  scaffoldState: scaffoldState,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplitNavigationButton({
    required BuildContext context,
    required int currentIndex,
    required double tileWidth,
    required double iconSize,
    required MainScaffoldState? scaffoldState,
  }) {
    final bool isOnChatPage = _isOnChatPage(currentIndex);
    return Container(
      width: tileWidth,
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: _getContainerDecoration(),
      child: Row(
        children: [
          // Home half
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (currentIndex != 0) {
                  // Reset chat selection when navigating to home
                  setState(() {
                    _selectedChatIndex = -1;
                  });
                  scaffoldState?.resetToHomePage();
                }
              },
              child: Container(
                decoration: _getButtonDecoration(
                  context,
                  currentIndex == 0 && !isOnChatPage,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.home,
                    size: iconSize,
                    color: _getActiveColor(context, currentIndex == 0 && !isOnChatPage),
                  ),
                ),
              ),
            ),
          ),

          // Divider
          Container(width: 1, color: Colors.white.withOpacity(0.3), height: 30),

          // Settings half
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (currentIndex != 2) {
                  // Reset chat selection when navigating to settings
                  setState(() {
                    _selectedChatIndex = -1;
                  });
                  scaffoldState?.navigateTo(2);
                }
              },
              child: Container(
                decoration: _getButtonDecoration(
                  context,
                  currentIndex == 2 && !isOnChatPage,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.settings,
                    size: iconSize,
                    color: _getActiveColor(context, currentIndex == 2 && !isOnChatPage),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectsButton({
    required BuildContext context,
    required int currentIndex,
    required double tileWidth,
    required double iconSize,
    required MainScaffoldState? scaffoldState,
  }) {
    final bool isOnChatPage = _isOnChatPage(currentIndex);
    final bool isSelected = currentIndex == 1 && !isOnChatPage;

    return Container(
      width: tileWidth,
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: _getContainerDecoration(),
      child: GestureDetector(
        onTap: () {
          if (!isSelected) {
            // Reset chat selection when navigating to projects
            setState(() {
              _selectedChatIndex = -1;
            });
            scaffoldState?.navigateTo(1);
          }
        },
        child: Container(
          decoration: _getButtonDecoration(context, isSelected),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.description,
                  size: iconSize,
                  color: _getActiveColor(context, isSelected),
                ),
                Text(
                  'Projects',
                  style: TextStyle(
                    color: _getActiveColor(context, isSelected),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SidebarTile extends StatefulWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final double? iconSize;
  final double? width;

  const SidebarTile({
    super.key,
    required this.icon,
    this.isSelected = false,
    required this.onTap,
    this.iconSize,
    this.width,
  });

  @override
  State<SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<SidebarTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isActive = widget.isSelected || _isPressed;

    return GestureDetector(
      onTap: () {
        if (!widget.isSelected) {
          setState(() => _isPressed = true);
          widget.onTap();
          Future.delayed(const Duration(milliseconds: 200), () {
            if (mounted) setState(() => _isPressed = false);
          });
        } else {
          widget.onTap();
        }
      },
      child: Container(
        width: widget.width ?? 40,
        height: 40,
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
        child: Center(
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color:
                isActive
                    ? Theme.of(context).colorScheme.primary
                    : AppTheme.text.withOpacity(0.7),
          ),
        ),
      ),
    );
  }
}
