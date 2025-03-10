import 'package:flutter/material.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';

class AppSidebar extends StatelessWidget {
  final int? selectedIndex;
  final double sidebarWidth;
  
  const AppSidebar({
    super.key, 
    this.selectedIndex,
    this.sidebarWidth = 90, // Default width matching MainScaffold default
  });

  @override
  Widget build(BuildContext context) {
    // Get the current navigation index from the context if not provided
    final MainScaffoldState? scaffoldState = MainScaffold.of(context);
    final int currentIndex = selectedIndex ?? 0;
    const double sideBarIconSize = 30;
    
    // Calculate tile width based on sidebar width
    final double tileWidth = sidebarWidth - 30; // Give some padding
    
    return Material(
      color: AppTheme.sideBarBackground.withValues(alpha: 0.1),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 56.0,
            padding: const EdgeInsets.only(left: 10, right: 10, top: 8, bottom: 8),
            decoration: BoxDecoration(
              color: AppTheme.accent,
              border: Border.all(
                color: AppTheme.appBarLine.withValues(alpha: 0.3),
                width: 1.0,
              ),
              // Add border radius to make it look better with full border
              borderRadius: BorderRadius.circular(0.0),
            ),
            child: Align(
              alignment: Alignment.center,
              child: CircleAvatar(
                backgroundColor: Colors.white,
                radius: 18, // Slightly reduced radius to prevent overflow
                child: Text(
                  'M8',
                  style: TextStyle(
                    fontSize: 18, // Adjusted for smaller avatar
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Home tile
          SidebarTile(
            icon: Icons.home,
            isSelected: currentIndex == 0,
            iconSize: sideBarIconSize,
            width: tileWidth,
            onTap: () {
              if (currentIndex != 0) {
                scaffoldState?.resetToHomePage();
              }
            },
          ),
          // Projects tile
          SidebarTile(
            icon: Icons.description,
            isSelected: currentIndex == 1,
            iconSize: sideBarIconSize,
            width: tileWidth,
            onTap: () {
              if (currentIndex != 1) {
                scaffoldState?.navigateTo(1);
              }
            },
          ),
          // Settings tile
          SidebarTile(
            icon: Icons.settings,
            isSelected: currentIndex == 2,
            iconSize: sideBarIconSize,
            width: tileWidth,
            onTap: () {
              if (currentIndex != 2) {
                scaffoldState?.navigateTo(2);
              }
            },
          ),
          const Divider(
            height: 8,
            thickness: 1,
          ),
          // Help tile
          SidebarTile(
            icon: Icons.help,
            iconSize: sideBarIconSize,
            width: tileWidth,
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Help & Feedback'),
                  content: const Text('Need help? Contact us at support@mars8.com'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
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
    // Use either the selected state from parent or the pressed state
    final bool isActive = widget.isSelected || _isPressed;
    
    return Center(
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // For non-selected items that need temporary pressed state
            if (!widget.isSelected) {
              setState(() {
                _isPressed = true;
              });
              
              // Execute the callback
              widget.onTap();
              
              // Reset the pressed state after a short delay
              Future.delayed(const Duration(milliseconds: 200), () {
                if (mounted) {
                  setState(() {
                    _isPressed = false;
                  });
                }
              });
            } else {
              // Just execute the callback for already selected items
              widget.onTap();
            }
          },
          child: Center(
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: isActive
                  ? Theme.of(context).colorScheme.primary
                  : Colors.black.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }
} 