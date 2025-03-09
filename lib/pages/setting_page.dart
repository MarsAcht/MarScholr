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
    // Update to use MainScaffold's navigation instead of NavigationState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Set the navigation index to Settings (2) when this page is loaded
      MainScaffold.of(context)?.navigateTo(2);
    });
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