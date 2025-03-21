import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models/project.dart';
import '../main_scaffold.dart';
import '../theme/app_theme.dart';
import '../widgets/chat_widget.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  // Value notifier to force rebuild of the FutureBuilder
  final _refreshNotifier = ValueNotifier<bool>(false);
  
  // Chat widget reference
  final GlobalKey<ChatWidgetState> _chatKey = GlobalKey<ChatWidgetState>();
  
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

  // Handle chat message from the ChatWidget
  // This is only used as a fallback when API service is disabled
  void _handleChatMessage(String message) {
    // When API service is enabled in ChatWidget, this callback won't be used
    // as the widget will handle the API communication directly
    _chatKey.currentState?.setTyping(true);
    
    // Simulate AI response after a delay
    Future.delayed(const Duration(seconds: 1), () {
      _chatKey.currentState?.addAssistantMessage(
        'I received your message: "$message". This is a simulated response from the AI assistant.'
      );
      _chatKey.currentState?.setTyping(false);
    });
  }
  
  Widget _buildBody() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      // Use LayoutBuilder to get the available size
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            height: constraints.maxHeight, // Take full available height
            child: ChatWidget(
              key: _chatKey,
              placeholderText: 'Ask me anything about your project or LaTeX!',
              useApiService: true,
              onSendMessage: _handleChatMessage,
            ),
          );
        },
      ),
    );
  }


}
