import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'pages/project_page.dart';
import 'pages/setting_page.dart';
import 'pages/chat_page.dart';
import 'widgets/sidebar.dart';
import 'theme/app_theme.dart';

class MainScaffold extends StatefulWidget {
  final double sidebarWidth;
  
  const MainScaffold({
    super.key, 
    this.sidebarWidth = 250,
  });

  // Static method to get the current state
  static MainScaffoldState? of(BuildContext context) {
    return context.findAncestorStateOfType<MainScaffoldState>();
  }

  @override
  State<MainScaffold> createState() => MainScaffoldState();
}

class MainScaffoldState extends State<MainScaffold> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _isSidebarVisible = true; // State variable to track sidebar visibility
  
  // ValueNotifier to notify listeners when sidebar visibility changes
  final ValueNotifier<bool> sidebarVisibleNotifier = ValueNotifier<bool>(true);
  
  late AnimationController _animationController;
  late Animation<double> _sidebarAnimation;
  
  // Current chat data
  String? _currentChatId;
  String? _currentChatTitle;
  
  // List of pages to display
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    // Setup animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    
    // Initialize the animation with the full sidebar width
    _sidebarAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    // Set initial value of animation
    _animationController.value = 1.0;
    
    // Initialize pages
    _initializePages();
    
    // Ensure we always start with the home page
    resetToHomePage();
  }
  
  // Initialize the pages list
  void _initializePages() {
    _pages = [
      const HomePage(),
      const ProjectPage(),
      const SettingPage(),
      ChatPage(chatId: _currentChatId, chatTitle: _currentChatTitle),
    ];
  }
  
  @override
  void dispose() {
    sidebarVisibleNotifier.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // Public method to reset to home page
  void resetToHomePage() {
    setState(() {
      _selectedIndex = 0;
    });
  }

  // Public method to toggle sidebar visibility
  void toggleSidebar() {
    setState(() {
      _isSidebarVisible = !_isSidebarVisible;
      
      // Update the notifier to notify listeners
      sidebarVisibleNotifier.value = _isSidebarVisible;
      
      if (_isSidebarVisible) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  // Public method to get sidebar visibility state
  bool get isSidebarVisible => _isSidebarVisible;

  // Public method to navigate to a specific tab
  void navigateTo(int index, {String? chatId, String? chatTitle}) {
    setState(() {
      _selectedIndex = index;
      
      // If this is the chat page and we have chat data, update it
      if (index == 3 && (chatId != null || chatTitle != null)) {
        _currentChatId = chatId;
        _currentChatTitle = chatTitle;
        // Recreate the pages list with the updated chat data
        _initializePages();
      }
    });
  }
  
  // Public method to navigate to a specific chat
  void navigateToChat(String chatId, String chatTitle) {
    setState(() {
      _currentChatId = chatId;
      _currentChatTitle = chatTitle;
      // Recreate the pages list with the updated chat data
      _initializePages();
      // Set the index to the chat page (index 3)
      _selectedIndex = 3; // This is a special index for the chat page
    });
  }
  
  // Public method to update the chat title without navigating
  void updateChatTitle(String chatId, String newTitle) {
    if (_currentChatId == chatId) {
      setState(() {
        _currentChatTitle = newTitle;
        // Recreate the pages list with the updated chat data
        _initializePages();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Animated sidebar
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return SizeTransition(
                sizeFactor: _sidebarAnimation,
                axis: Axis.horizontal,
                child: SizedBox(
                  width: widget.sidebarWidth,
                  child: AppSidebar(
                    selectedIndex: _selectedIndex,
                    sidebarWidth: widget.sidebarWidth,
                  ),
                ),
              );
            },
          ),
          // Vertical divider between sidebar and content
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return SizeTransition(
                sizeFactor: _sidebarAnimation,
                axis: Axis.horizontal,
                child: const VerticalDivider(
                  color: AppTheme.appBarLine,
                  width: 0.5,
                ),
              );
            },
          ),
          // Main content area
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: _pages,
            ),
          ),
        ],
      ),
    );
  }
} 