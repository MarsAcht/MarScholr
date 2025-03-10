import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'pages/project_page.dart';
import 'pages/setting_page.dart';
import 'widgets/sidebar.dart';

class MainScaffold extends StatefulWidget {
  final double sidebarWidth;
  
  const MainScaffold({
    super.key, 
    this.sidebarWidth = 60,
  });

  // Static method to get the current state
  static MainScaffoldState? of(BuildContext context) {
    return context.findAncestorStateOfType<MainScaffoldState>();
  }

  @override
  State<MainScaffold> createState() => MainScaffoldState();
}

class MainScaffoldState extends State<MainScaffold> {
  int _selectedIndex = 0;
  
  // List of pages to display
  static const List<Widget> _pages = [
    HomePage(),
    ProjectPage(),
    SettingPage(),
  ];

  @override
  void initState() {
    super.initState();
    // Ensure we always start with the home page
    resetToHomePage();
  }

  // Public method to reset to home page
  void resetToHomePage() {
    setState(() {
      _selectedIndex = 0;
    });
  }

  // Public method to navigate to a specific tab
  void navigateTo(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Permanent sidebar (renamed from BottomNavigationBar)
          SizedBox(
            width: widget.sidebarWidth, // Use the customizable width
            child: AppSidebar(
              selectedIndex: _selectedIndex,
              sidebarWidth: widget.sidebarWidth, // Pass width to sidebar
            ),
          ),
          // Vertical divider between sidebar and content
          const VerticalDivider(
            width: 1,
            thickness: 1,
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