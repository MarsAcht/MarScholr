import 'package:flutter/material.dart';
import 'dart:ui';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';

class AppSidebar extends StatefulWidget {
  final int? selectedIndex;
  final double sidebarWidth;

  const AppSidebar({super.key, this.selectedIndex, this.sidebarWidth = 200});

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  int _selectedChatIndex = -1; // -1 means no selection

  // Sample chat history data - this would come from your actual chat history
  final List<Map<String, dynamic>> _chatHistory = [
    {'icon': Icons.description_outlined, 'label': 'Chat 1'},
    {'icon': Icons.description_outlined, 'label': 'Chat 2'},
  ];

  // Add a new chat to the list
  void _addNewChat() {
    setState(() {
      int newChatNumber = _chatHistory.length + 1;
      _chatHistory.add({
        'icon': Icons.description_outlined,
        'label': 'New Chat $newChatNumber',
      });
      // Select the newly added chat
      _selectedChatIndex = _chatHistory.length - 1;
    });
  }

  // Delete the selected chat
  void _deleteSelectedChat() {
    if (_selectedChatIndex >= 0 && _selectedChatIndex < _chatHistory.length) {
      setState(() {
        _chatHistory.removeAt(_selectedChatIndex);
        // Reset selection if we removed the last item
        if (_selectedChatIndex >= _chatHistory.length) {
          _selectedChatIndex =
              _chatHistory.isEmpty ? -1 : _chatHistory.length - 1;
        }
      });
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

  // Build a list of sidebar buttons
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
          ..._chatHistory.asMap().entries.map((entry) {
            final int index = entry.key;
            final Map<String, dynamic> chat = entry.value;
            return _buildSidebarButton(
              context: context,
              icon: chat['icon'],
              label: chat['label'],
              onTap: () {
                setState(() {
                  _selectedChatIndex = index;
                });
                // Handle chat selection logic here
              },
              isSelected: _selectedChatIndex == index,
            );
          }).toList(),
        ],
      ),
    );
  }

  // Build a single sidebar button
  Widget _buildSidebarButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isSelected = false,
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
            Text(
              label,
              style: TextStyle(
                color: _getActiveColor(context, isSelected),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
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
                  scaffoldState?.resetToHomePage();
                }
              },
              child: Container(
                decoration: _getButtonDecoration(
                  context,
                  currentIndex == 0,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.home,
                    size: iconSize,
                    color: _getActiveColor(context, currentIndex == 0),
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
                  scaffoldState?.navigateTo(2);
                }
              },
              child: Container(
                decoration: _getButtonDecoration(
                  context,
                  currentIndex == 2,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.settings,
                    size: iconSize,
                    color: _getActiveColor(context, currentIndex == 2),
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
    final bool isSelected = currentIndex == 1;

    return Container(
      width: tileWidth,
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: _getContainerDecoration(),
      child: GestureDetector(
        onTap: () {
          if (!isSelected) {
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
