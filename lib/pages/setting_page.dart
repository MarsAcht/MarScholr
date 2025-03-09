import 'package:flutter/material.dart';
import '../main_scaffold.dart';
import '../widgets/drawer.dart';
import '../theme/app_theme.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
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
      key: _scaffoldKey,
      appBar: AppBar(
        title: null,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
      ),
      drawer: const AppDrawer(selectedIndex: 2),
      body: const Center(
        child: Text('Settings page is empty'),
      ),
    );
  }
} 