import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../theme/styled_component.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  // Value notifier to force rebuild of the FutureBuilder
  final _refreshNotifier = ValueNotifier<bool>(false);
  
  @override
  void initState() {
    super.initState();
    // Register as an observer to detect when the app comes to the foreground
    WidgetsBinding.instance.addObserver(this);
    // Removing the navigation call that was causing the issue
    // We don't need to force navigation to this page when it's loaded
    // as the MainScaffold will handle navigation properly
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Force rebuild when app is resumed
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldState = MainScaffold.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppTheme.backgroundGradient,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.white.withOpacity(0.2),
          elevation: 0,
          title: Text(
            'MarScholr',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.text,
              fontSize: 18,
            ),
          ),
          // centerTitle: true,
          automaticallyImplyLeading: false,
          leading: scaffoldState != null
              ? ValueListenableBuilder<bool>(
                  valueListenable: scaffoldState.sidebarVisibleNotifier,
                  builder: (context, isVisible, child) {
                    return IconButton(
                      icon: Icon(isVisible ? Icons.menu_open : Icons.menu),
                      onPressed: () {
                        scaffoldState.toggleSidebar();
                      },
                      tooltip: isVisible ? 'Hide sidebar' : 'Show sidebar',
                    );
                  },
                )
              : null,
          actions: _buildAppBarActions(context),
        ),
        body: _buildBody(),
      ),
    );
  }
  
  List<Widget> _buildAppBarActions(BuildContext context) {
    return [
      // Project count badge
      // Use Consumer to listen to AppState changes
      Consumer<AppState>(
        builder: (context, appState, _) {
          return ValueListenableBuilder<bool>(
            valueListenable: _refreshNotifier,
            builder: (context, _, __) {
              return FutureBuilder<Map<String, int>>(
                future: appState.getProjectStats(),
                builder: (context, snapshot) {
                  // Debug print to see what's in the snapshot
                  if (snapshot.hasData) {
                    print('Home Page - Project Stats: ${snapshot.data}');
                  } else if (snapshot.hasError) {
                    print('Home Page - Error getting project stats: ${snapshot.error}');
                  }
                  final count = snapshot.hasData && snapshot.data!.containsKey('total') 
                      ? snapshot.data!['total'] : 0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Chip(
                      label: Text(
                        '$count Projects',
                        style: TextStyle(fontSize: 12, color: Colors.white),
                      ),
                      backgroundColor: AppTheme.accent.withValues(alpha: 0.7),
                      visualDensity: VisualDensity.compact,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      
      // Comment count badge
      Padding(
        padding: const EdgeInsets.only(right: 12.0),
        child: Chip(
          label: Text(
            '0 Comments',
            style: TextStyle(fontSize: 12, color: Colors.white),
          ),
          backgroundColor: AppTheme.warning.withOpacity(0.7),
          visualDensity: VisualDensity.compact,
        ),
      ),
      
      // Refresh button
      IconButton(
        icon: Icon(Icons.refresh),
        onPressed: () {
          // Toggle the notifier to force a rebuild
          _refreshNotifier.value = !_refreshNotifier.value;
        },
        tooltip: 'Refresh Project Count',
      ),
    ];
  }

  Widget _buildBody() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GlassContainer(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.school,
                    size: 64,
                    color: AppTheme.text,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Welcome to MarScholr',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your LaTeX Editor for Academic Writing',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildFeatureCard(
                        icon: Icons.edit_document,
                        title: 'Projects',
                        description: 'Manage your LaTeX projects',
                        onTap: () {
                          final scaffoldState = MainScaffold.of(context);
                          if (scaffoldState != null) {
                            scaffoldState.navigateTo(1); // Navigate to Projects page
                          }
                        },
                      ),
                      const SizedBox(width: 16),
                      _buildFeatureCard(
                        icon: Icons.chat_bubble_outline,
                        title: 'Chat',
                        description: 'Get AI assistance with your writing',
                        onTap: () {
                          // Open the sidebar to show chat options
                          final scaffoldState = MainScaffold.of(context);
                          if (scaffoldState != null && !scaffoldState.isSidebarVisible) {
                            scaffoldState.toggleSidebar();
                          }
                        },
                      ),
                      const SizedBox(width: 16),
                      _buildFeatureCard(
                        icon: Icons.settings,
                        title: 'Settings',
                        description: 'Configure your preferences',
                        onTap: () {
                          final scaffoldState = MainScaffold.of(context);
                          if (scaffoldState != null) {
                            scaffoldState.navigateTo(2); // Navigate to Settings page
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppTheme.text),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }


}
