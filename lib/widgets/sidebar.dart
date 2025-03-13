import 'package:flutter/material.dart';
import 'dart:ui';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';

class AppSidebar extends StatelessWidget {
  final int? selectedIndex;
  final double sidebarWidth;
  
  const AppSidebar({
    super.key, 
    this.selectedIndex,
    this.sidebarWidth = 200,
  });

  @override
  Widget build(BuildContext context) {
    final MainScaffoldState? scaffoldState = MainScaffold.of(context);
    final int currentIndex = selectedIndex ?? 0;
    const double sideBarIconSize = 30;
    final double tileWidth = sidebarWidth - 30;
    const double topDistance = 150;
    
    return Container(
      width: sidebarWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppTheme.backgroundGradient,
          stops: const [0.3, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Navigation menu at bottom
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: topDistance,
            child: _buildNavigationMenu(context, currentIndex, tileWidth, sideBarIconSize, scaffoldState),
          ),
          // Top scrollable content area
          Positioned.fill(
            top: topDistance,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    const SizedBox(height: 4),
                    // Profile and status section with blur effect
                    _buildProfileSection(context),
                    // const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    return GlassContainer(
      child: Column(
        children: [
          // User profile card
          const ProfileCard(),
          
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

  Widget _buildNavigationMenu(
    BuildContext context, 
    int currentIndex, 
    double tileWidth, 
    double iconSize, 
    MainScaffoldState? scaffoldState
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: const BorderRadius.only(
          // topLeft: Radius.circular(20),
          // topRight: Radius.circular(20),
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), // Reduced vertical padding by 1 pixel
        child: Column(
          children: [
            // Home and Settings split button
            _buildSplitNavigationButton(
              context: context, 
              currentIndex: currentIndex, 
              tileWidth: tileWidth, 
              iconSize: iconSize, 
              scaffoldState: scaffoldState
            ),
            
            // Projects button
            _buildProjectsButton(
              context: context, 
              currentIndex: currentIndex, 
              tileWidth: tileWidth, 
              iconSize: iconSize, 
              scaffoldState: scaffoldState
            ),
          ],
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
      margin: const EdgeInsets.symmetric(vertical: 7), // Reduced vertical margin by 1 pixel
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Home half
          Expanded(
            child: InkWell(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
              onTap: () {
                if (currentIndex != 0) {
                  scaffoldState?.resetToHomePage();
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: currentIndex == 0 ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : Colors.transparent,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.home,
                    size: iconSize,
                    color: currentIndex == 0
                        ? Theme.of(context).colorScheme.primary
                        : AppTheme.text.withOpacity(0.7),
                  ),
                ),
              ),
            ),
          ),
          
          // Divider
          Container(
            width: 1,
            color: Colors.white.withOpacity(0.3),
            height: 30,
          ),
          
          // Settings half
          Expanded(
            child: InkWell(
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
              onTap: () {
                if (currentIndex != 2) {
                  scaffoldState?.navigateTo(2);
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: currentIndex == 2 ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : Colors.transparent,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.settings,
                    size: iconSize,
                    color: currentIndex == 2
                        ? Theme.of(context).colorScheme.primary
                        : AppTheme.text.withOpacity(0.7),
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
    return Container(
      width: tileWidth,
      height: 44,
      margin: const EdgeInsets.symmetric(vertical: 7), // Reduced vertical margin by 1 pixel
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (currentIndex != 1) {
            scaffoldState?.navigateTo(1);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: currentIndex == 1 ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.description,
                  size: iconSize,
                  color: currentIndex == 1
                      ? Theme.of(context).colorScheme.primary
                      : AppTheme.text.withOpacity(0.7),
                ),
                Text(
                  'Projects',
                  style: TextStyle(
                    color: currentIndex == 1
                        ? Theme.of(context).colorScheme.primary
                        : AppTheme.text.withOpacity(0.7),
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
                  : AppTheme.text.withOpacity(0.7),
            ),
          ),
        ),
      ),
    );
  }
} 