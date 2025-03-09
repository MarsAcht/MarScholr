import 'package:flutter/material.dart';
import '../main_scaffold.dart';

class AppDrawer extends StatelessWidget {
  final int? selectedIndex;
  
  const AppDrawer({super.key, this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    // Get the current navigation index from the context if not provided
    final MainScaffoldState? scaffoldState = MainScaffold.of(context);
    final int currentIndex = selectedIndex ?? 0;
    
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: const Text('Michael Liu'),
            accountEmail: const Text('michael.liu@example.com'),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                'M8',
                style: TextStyle(
                  fontSize: 24,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Dashboard'),
            selected: currentIndex == 0,
            onTap: () {
              Navigator.pop(context); // Close the drawer
              if (currentIndex != 0) {
                scaffoldState?.resetToHomePage();
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Projects'),
            selected: currentIndex == 1,
            onTap: () {
              Navigator.pop(context); // Close the drawer
              if (currentIndex != 1) {
                // Navigate to Projects tab
                scaffoldState?.navigateTo(1);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            selected: currentIndex == 2,
            onTap: () {
              Navigator.pop(context); // Close the drawer
              if (currentIndex != 2) {
                // Navigate to Settings tab
                scaffoldState?.navigateTo(2);
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.help),
            title: const Text('Help & Feedback'),
            onTap: () {
              // Show help
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
