import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../main_scaffold.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  @override
  void initState() {
    super.initState();
    // Update to use MainScaffold's navigation instead of NavigationState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Set the navigation index to Menu (2) when this page is loaded
      MainScaffold.of(context)?.navigateTo(2);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
        centerTitle: true,
      ),
      body: const Center(
        child: Text('Menu page is empty'),
      ),
    );
  }
} 