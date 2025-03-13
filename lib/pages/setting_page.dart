import 'package:flutter/material.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  @override
  void initState() {
    super.initState();
    // Removing the navigation call that was causing the issue
    // We don't need to force navigation to this page when it's loaded
    // as the MainScaffold will handle navigation properly
  }

  @override
  Widget build(BuildContext context) {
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
            'Settings',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.text,
              fontSize: 18,
            ),
          ),
          automaticallyImplyLeading: false,
          leading: (() {
            final scaffoldState = MainScaffold.of(context);
            return scaffoldState != null
              ? ValueListenableBuilder<bool>(
                  valueListenable: scaffoldState.sidebarVisibleNotifier,
                  builder: (context, isVisible, child) {
                    return IconButton(
                      icon: Icon(
                        isVisible ? Icons.menu_open : Icons.menu,
                      ),
                      onPressed: () {
                        scaffoldState.toggleSidebar();
                      },
                      tooltip: isVisible ? 'Hide sidebar' : 'Show sidebar',
                    );
                  },
                )
              : null;
          })(),
        ),
        body: Center(
          child: Card(
            elevation: 0,
            color: Colors.white.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: const Text(
                'Settings page is empty',
                style: TextStyle(color: AppTheme.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
} 