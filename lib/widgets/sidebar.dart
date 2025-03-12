import 'package:flutter/material.dart';
import 'dart:ui';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';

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
    
    return Container(
      width: sidebarWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade700,
            Colors.purple.shade700,
          ],
          stops: const [0.3, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Top scrollable content area
          Positioned.fill(
            bottom: 145,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    // Profile and status section with blur effect
                    _buildProfileSection(context),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
          
          // Navigation menu at bottom
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 145,
            child: _buildNavigationMenu(context, currentIndex, tileWidth, sideBarIconSize, scaffoldState),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              // User profile card
              _buildProfileCard(),
              
              // Quick action button
              _buildActionButton(
                icon: Icons.add_circle_outline,
                label: 'New Project',
                onTap: () {},
              ),
              
              // Status cards
              _buildStatusCard(
                title: 'Status: Online',
                progress: 0.7,
                subtitle: '4 active projects',
              ),
              
              _buildStatusCard(
                title: 'Status: Syncronized',
                progress: 0.1,
                subtitle: '1.2GB Cloud Storage Used',
              ),
              
              _buildStatusCard(
                title: 'Connected AI: DeepSeek R1',
                progress: 0.8,
                subtitle: '400/500 Queries Used',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Card(
      elevation: 0,
      color: Colors.white.withOpacity(0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 24,
              backgroundColor: Colors.white54,
              child: Icon(
                Icons.person,
                size: 28,
                color: Colors.black54,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'User Name',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'user@example.com',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white.withOpacity(0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Icon(icon, color: Colors.white70),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard({
    required String title,
    required double progress,
    required String subtitle,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white.withOpacity(0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.greenAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                Colors.white.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
          ],
        ),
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
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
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
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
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
                        : Colors.black.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ),
          
          // Divider
          Container(
            width: 1,
            color: Colors.grey.shade400,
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
                        : Colors.black.withValues(alpha: 0.6),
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
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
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
                      : Colors.black.withValues(alpha: 0.6),
                ),
                Text(
                  'Projects',
                  style: TextStyle(
                    color: currentIndex == 1
                        ? Theme.of(context).colorScheme.primary
                        : Colors.black.withValues(alpha: 0.6),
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
                  : Colors.black.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }
} 