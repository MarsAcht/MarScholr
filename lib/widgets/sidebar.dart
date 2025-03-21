import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:async';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';
import '../services/chat_history_service.dart';
import '../services/event_bus.dart';
import '../models/chat_history.dart';

// Constants
const double _kIconSize = 30;
const double _kButtonHeight = 44.0;
const double _kButtonVerticalMargin = 8.0;
const double _kAvatarHeight = 76.0;
const double _kSidebarBgAlpha = 0.6;
const BorderRadius _kBottomRoundedBorder = BorderRadius.only(
  bottomLeft: Radius.circular(20),
  bottomRight: Radius.circular(20),
);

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
  List<ChatHistoryEntry> _chatHistories = [];
  StreamSubscription? _chatEventSubscription;
  
  // Navigation indices
  static const int _homeIndex = 0;
  static const int _projectsIndex = 1;
  static const int _settingsIndex = 2;
  static const int _chatIndex = 3;
  
  bool _isOnChatPage(int index) => index == _chatIndex;

  @override
  void initState() {
    super.initState();
    _loadChatHistories();
    
    _chatEventSubscription = EventBus().chatEvents.listen((event) {
      if (event is ChatUpdatedEvent) {
        _loadChatHistories();
      }
    });
  }
  
  @override
  void dispose() {
    _chatEventSubscription?.cancel();
    super.dispose();
  }
  
  Future<void> _loadChatHistories() async {
    final histories = await ChatHistoryService.getChatHistories();
    
    setState(() {
      _chatHistories = histories;
      
      // Maintain selected chat state only if a chat was previously selected
      if (_selectedChatId != null) {
        _selectedChatIndex = _chatHistories.indexWhere((chat) => chat.id == _selectedChatId);
        if (_selectedChatIndex == -1) {
          // If previously selected chat no longer exists, clear selection
          _selectedChatIndex = -1;
          _selectedChatId = null;
        }
      }
      // No automatic selection of the first chat when loading
    });
  }

  Future<String?> _showTextInputDialog({
    required String title, 
    required String hint,
    String? initialValue,
    String? defaultValue,
  }) async {
    final TextEditingController textController = TextEditingController(text: initialValue);
    
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(title, style: TextStyle(color: AppTheme.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Enter a $hint:',
              style: TextStyle(color: AppTheme.text.withOpacity(0.8)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: textController,
              autofocus: true,
              style: TextStyle(color: AppTheme.text),
              decoration: InputDecoration(
                hintText: hint,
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
                final returnValue = value.isEmpty 
                    ? defaultValue 
                    : value;
                Navigator.of(context).pop(returnValue);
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
              final returnValue = value.isEmpty 
                  ? defaultValue
                  : value;
              Navigator.of(context).pop(returnValue);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _addNewChat() async {
    final String? chatName = await _showTextInputDialog(
      title: 'New Chat',
      hint: 'name for this chat',
      defaultValue: 'New Chat',
    );
    
    if (chatName == null) return;
    
    final newChat = await ChatHistoryService.createNewChat(title: chatName);
    
    setState(() {
      _chatHistories.insert(0, newChat);
      _selectedChatIndex = 0;
      _selectedChatId = newChat.id;
    });
    
    _navigateToChat(newChat.id, newChat.title);
  }

  void _deleteSelectedChat() async {
    if (_selectedChatIndex < 0 || _selectedChatIndex >= _chatHistories.length) return;
    
    final chatToDelete = _chatHistories[_selectedChatIndex];
    
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          'Delete Chat',
          style: TextStyle(color: AppTheme.text),
        ),
        content: Text(
          'Are you sure you want to delete "${chatToDelete.title}"?',
          style: TextStyle(color: AppTheme.text.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppTheme.text.withOpacity(0.7)),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm != true) return;
    
    await ChatHistoryService.deleteChatHistory(chatToDelete.id);
    
    setState(() {
      _chatHistories.removeAt(_selectedChatIndex);
      
      if (_chatHistories.isEmpty) {
        _selectedChatIndex = -1;
        _selectedChatId = null;
        _navigateToChat('', 'Chat');
      } else {
        _selectedChatIndex = _selectedChatIndex >= _chatHistories.length
            ? _chatHistories.length - 1
            : _selectedChatIndex;
        _selectedChatId = _chatHistories[_selectedChatIndex].id;
        _navigateToChat(
          _chatHistories[_selectedChatIndex].id,
          _chatHistories[_selectedChatIndex].title
        );
      }
    });
  }

  void _renameSelectedChat() async {
    if (_selectedChatIndex < 0 || _selectedChatIndex >= _chatHistories.length) return;
    
    final chatToRename = _chatHistories[_selectedChatIndex];
    
    final String? newName = await _showTextInputDialog(
      title: 'Rename Chat',
      hint: 'name for this chat',
      initialValue: chatToRename.title,
    );
    
    if (newName == null) return;
    
    final updatedChat = chatToRename.copyWith(
      title: newName,
      lastModified: DateTime.now(),
    );
    
    await ChatHistoryService.saveChatHistory(updatedChat);
    
    setState(() {
      _chatHistories[_selectedChatIndex] = updatedChat;
    });
    
    _updateChatTitle(updatedChat.id, newName);
  }

  void _navigateToChat(String chatId, String chatTitle) {
    final scaffoldState = MainScaffold.of(context);
    scaffoldState?.navigateToChat(chatId, chatTitle);
  }
  
  void _updateChatTitle(String chatId, String title) {
    final scaffoldState = MainScaffold.of(context);
    scaffoldState?.updateChatTitle(chatId, title);
  }
  
  void _navigateTo(int index) {
    final scaffoldState = MainScaffold.of(context);
    
    setState(() {
      _selectedChatIndex = -1;
    });
    
    if (index == _homeIndex) {
      scaffoldState?.resetToHomePage();
    } else {
      scaffoldState?.navigateTo(index);
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return weekdays[date.weekday - 1];
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final int currentIndex = widget.selectedIndex ?? 0;
    final double tileWidth = widget.sidebarWidth - 30;
    
    final sidebarBgGradientColor = AppTheme.backgroundGradient
        .map((color) => color.withValues(alpha: _kSidebarBgAlpha))
        .toList();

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
          preferredSize: Size.fromHeight(_calculateNavigationMenuHeight()),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _buildNavigationMenu(context, currentIndex, tileWidth),
          ),
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                SizedBox(
                  height: _calculateNavigationMenuHeight() +
                      MediaQuery.of(context).viewPadding.top,
                ),
                _buildProfileSection(),
                const SizedBox(height: 8),
                _buildChatHistorySection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _calculateNavigationMenuHeight() {
    // Base padding + buttons + avatar height
    const double basePadding = 24.0; // 12.0 top + 12.0 bottom
    const double buttonTotalHeight = _kButtonHeight + _kButtonVerticalMargin;
    const int buttonCount = 2;
    
    return basePadding + (buttonTotalHeight * buttonCount) + _kAvatarHeight;
  }

  Widget _buildNavigationMenu(BuildContext context, int currentIndex, double tileWidth) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      child: ClipRRect(
        borderRadius: _kBottomRoundedBorder,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: _kBottomRoundedBorder,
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
                // Profile card
                Container(child: ProfileCard()),

                // Home/Settings split button
                _buildNavigationButton(
                  isFirstActive: currentIndex == _homeIndex && !_isOnChatPage(currentIndex),
                  isSecondActive: currentIndex == _settingsIndex && !_isOnChatPage(currentIndex),
                  firstIcon: Icons.home,
                  secondIcon: Icons.settings,
                  onFirstTap: () => _navigateTo(_homeIndex),
                  onSecondTap: () => _navigateTo(_settingsIndex),
                  width: tileWidth,
                ),

                // Projects button
                _buildSingleButton(
                  icon: Icons.description,
                  label: 'Projects',
                  isActive: currentIndex == _projectsIndex && !_isOnChatPage(currentIndex),
                  onTap: () => _navigateTo(_projectsIndex),
                  width: tileWidth,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildNavigationButton({
    required bool isFirstActive,
    required bool isSecondActive,
    required IconData firstIcon,
    required IconData secondIcon,
    required VoidCallback onFirstTap,
    required VoidCallback onSecondTap,
    required double width,
  }) {
    return Container(
      width: width,
      height: _kButtonHeight,
      margin: const EdgeInsets.symmetric(
        vertical: _kButtonVerticalMargin / 2,
        horizontal: 4,
      ),
      decoration: _getContainerDecoration(),
      child: Row(
        children: [
          // First button
          Expanded(
            child: GestureDetector(
              onTap: onFirstTap,
              child: Container(
                decoration: _getButtonDecoration(
                  isFirstActive,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    firstIcon,
                    size: _kIconSize,
                    color: _getActiveColor(isFirstActive),
                  ),
                ),
              ),
            ),
          ),

          // Divider
          Container(width: 1, color: Colors.white.withOpacity(0.3), height: 30),

          // Second button
          Expanded(
            child: GestureDetector(
              onTap: onSecondTap,
              child: Container(
                decoration: _getButtonDecoration(
                  isSecondActive,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    secondIcon,
                    size: _kIconSize,
                    color: _getActiveColor(isSecondActive),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required double width,
  }) {
    return Container(
      width: width,
      height: _kButtonHeight,
      margin: const EdgeInsets.symmetric(
        vertical: _kButtonVerticalMargin / 2,
        horizontal: 4,
      ),
      decoration: _getContainerDecoration(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: _getButtonDecoration(isActive),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: _kIconSize,
                  color: _getActiveColor(isActive),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: _getActiveColor(isActive),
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

  Widget _buildProfileSection() {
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

  Widget _buildChatHistorySection() {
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
                _buildChatActionButtons(),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white24),
          const SizedBox(height: 4),
          ..._buildChatHistoryItems(),
        ],
      ),
    );
  }
  
  Widget _buildChatActionButtons() {
    final bool hasSelectedChat = _selectedChatIndex >= 0;
    
    return Row(
      children: [
        // New chat button
        _buildIconButton(
          icon: Icons.add,
          onTap: _addNewChat,
        ),
        const SizedBox(width: 8),
        
        // Rename chat button
        _buildIconButton(
          icon: Icons.edit,
          onTap: hasSelectedChat ? _renameSelectedChat : null,
          isEnabled: hasSelectedChat,
        ),
        const SizedBox(width: 8),
        
        // Delete chat button
        _buildIconButton(
          icon: Icons.delete_outline,
          onTap: hasSelectedChat ? _deleteSelectedChat : null,
          isEnabled: hasSelectedChat,
        ),
        const SizedBox(width: 4),
      ],
    );
  }
  
  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback? onTap,
    bool isEnabled = true,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isEnabled
              ? AppTheme.text.withOpacity(0.7)
              : AppTheme.text.withOpacity(0.3),
        ),
      ),
    );
  }
  
  List<Widget> _buildChatHistoryItems() {
    return _chatHistories.asMap().entries.map((entry) {
      final int index = entry.key;
      final ChatHistoryEntry chat = entry.value;
      
      return _buildSidebarButton(
        icon: Icons.chat_outlined,
        label: chat.title,
        subtitle: '${chat.messages.length} messages · ${_formatDate(chat.lastModified)}',
        onTap: () {
          setState(() {
            _selectedChatIndex = index;
            _selectedChatId = chat.id;
          });
          _navigateToChat(chat.id, chat.title);
        },
        isSelected: _selectedChatIndex == index,
      );
    }).toList();
  }
  
  Widget _buildSidebarButton({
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
        decoration: _getButtonDecoration(isSelected),
        child: Row(
          children: [
            Icon(icon, size: 20, color: _getActiveColor(isSelected)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: _getActiveColor(isSelected),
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

  // Style helpers
  BoxDecoration _getContainerDecoration({BorderRadius? borderRadius}) {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: borderRadius ?? BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
    );
  }

  Color _getActiveColor(bool isSelected) {
    return isSelected
        ? Colors.black.withOpacity(0.7)
        : AppTheme.text.withOpacity(0.7);
  }

  BoxDecoration _getButtonDecoration(
    bool isSelected, {
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: isSelected 
          ? Colors.white.withValues(alpha: 0.8) 
          : Colors.transparent,
      borderRadius: borderRadius ?? BorderRadius.circular(12),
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
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : AppTheme.text.withOpacity(0.7),
          ),
        ),
      ),
    );
  }
}