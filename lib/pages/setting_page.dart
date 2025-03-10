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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black.withValues(alpha: 0.8),
            fontSize: 20,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: const Center(
        child: Text('Settings page is empty'),
      ),
    );
  }
} 