import 'package:flutter/material.dart';
import '../main_scaffold.dart';

class AppSidebar extends StatelessWidget {
  final int? selectedIndex;
  
  const AppSidebar({super.key, this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    // Get the current navigation index from the context if not provided
    final MainScaffoldState? scaffoldState = MainScaffold.of(context);
    final int currentIndex = selectedIndex ?? 0;
    const double sideBarIconSize = 30;
    
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 90,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 30,
                  child: Text(
                    'M8',
                    style: TextStyle(
                      fontSize: 24,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Home tile
          SidebarTile(
            icon: Icons.home,
            isSelected: currentIndex == 0,
            iconSize: sideBarIconSize,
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
            onTap: () {
              if (currentIndex != 2) {
                scaffoldState?.navigateTo(2);
              }
            },
          ),
          const Divider(
            height: 24,
            thickness: 1,
          ),
          // Help tile
          SidebarTile(
            icon: Icons.help,
            iconSize: sideBarIconSize,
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

  const SidebarTile({
    super.key,
    required this.icon,
    this.isSelected = false,
    required this.onTap,
    this.iconSize,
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
        width: 60,
        height: 60,
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? Theme.of(context).colorScheme.primaryContainer
              : Colors.transparent,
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
                  ? Colors.white
                  : Theme.of(context).iconTheme.color,
            ),
          ),
        ),
      ),
    );
  }
} 