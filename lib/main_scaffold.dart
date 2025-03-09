import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'pages/project_page.dart';
import 'pages/setting_page.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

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

  void _onItemTapped(int index) {
    navigateTo(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description),
            label: 'Projects',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        onTap: _onItemTapped,
      ),
    );
  }
} 