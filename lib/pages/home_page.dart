import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models/project.dart';
import '../main_scaffold.dart';
import '../theme/styled_component.dart';
import '../theme/app_theme.dart';

// Chat message model
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.isUser, DateTime? timestamp})
    : timestamp = timestamp ?? DateTime.now();
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    // Removing the navigation call that was causing the issue
    // We don't need to force navigation to this page when it's loaded
    // as the MainScaffold will handle navigation properly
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
            'Mars8 Editor',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.text,
              fontSize: 18,
            ),
          ),
          // centerTitle: true,
          automaticallyImplyLeading: false,
          leading:
              scaffoldState != null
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
          actions: [],
        ),
        body: _buildBody(),
      ),
    );
  }

  // Controller for the chat input field
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  // Send a message and get a response
  void _handleSendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: _messageController.text, isUser: true));
      _isTyping = true;
    });

    String userMessage = _messageController.text;
    _messageController.clear();

    // Simulate AI response after a delay
    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _messages.add(
          ChatMessage(
            text:
                'I received your message: "$userMessage". This is a simulated response from the AI assistant.',
            isUser: false,
          ),
        );
        _isTyping = false;
      });
    });
  }

  Widget _buildBody() {
    final appState = Provider.of<AppState>(context);

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Card Section
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              color: Colors.white.withOpacity(0.1),
              child: Container(
                height: 190,
                child: Row(
                  children: [
                    // Image section
                    Expanded(
                      flex: 3,
                      child: Container(
                        decoration: BoxDecoration(
                          image: DecorationImage(
                            image: AssetImage('assets/images/banner.jpg'),
                            // Fallback to a gradient if image is not available
                            onError: (exception, stackTrace) {},
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    // Text content section
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 12.0,
                        ),
                        color: AppTheme.surface.withOpacity(0.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.text.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'NEW',
                                style: TextStyle(
                                  color: AppTheme.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Chat About Your Project',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.text,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 6),
                            Flexible(
                              child: Text(
                                'Boost your research with our intuitive editor and cutting-edge AI assistant',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 14,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: () {
                                // Navigate to featured content
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                                minimumSize: Size(100, 34),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Text('Start'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),

            // Chat Section
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: GlassContainer(
                borderRadius: 16.0,
                opacity: 0.15,
                blurSigma: 8.0,
                borderColor: Colors.white.withOpacity(0.3),
                borderWidth: 1.0,
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Chat messages area
                    Container(
                      height: 300,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(12),
                      child:
                          _messages.isEmpty
                              ? Center(
                                child: Text(
                                  'Ask me anything about your project or LaTeX!',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              )
                              : ListView.builder(
                                itemCount: _messages.length,
                                reverse: false,
                                itemBuilder: (context, index) {
                                  return _buildChatMessage(_messages[index]);
                                },
                              ),
                    ),
                    const SizedBox(height: 12),
                    // Typing indicator
                    if (_isTyping)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceVariant,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(width: 4),
                                    _buildDot(),
                                    _buildDot(),
                                    _buildDot(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Input field and send button
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: InputDecoration(
                              hintText: 'Type your message...',
                              hintStyle: TextStyle(
                                color: AppTheme.textSecondary,
                              ),
                              filled: true,
                              fillColor: Colors.black.withOpacity(0.2),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            style: TextStyle(color: AppTheme.text),
                            onSubmitted: (_) => _handleSendMessage(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(Icons.send, color: Colors.white),
                            onPressed: _handleSendMessage,
                            tooltip: 'Send message',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Stats section
            Row(
              children: [
                const SizedBox(width: 4),
                Expanded(
                  child: FutureBuilder<Map<String, int>>(
                    future: appState.getProjectStats(),
                    builder: (context, snapshot) {
                      final total =
                          snapshot.hasData ? snapshot.data!['total'] : 0;
                      return _buildStatCard(
                        context,
                        'Projects',
                        total.toString(),
                        Icons.folder,
                        AppTheme.accent,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Comments',
                    '0',
                    Icons.comment,
                    AppTheme.warning,
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return GlassContainer(
      borderRadius: 16.0,
      opacity: 0.15,
      blurSigma: 8.0,
      borderColor: Colors.white.withOpacity(0.3),
      borderWidth: 1.0,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.text,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Build a single chat message bubble
  Widget _buildChatMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            CircleAvatar(
              backgroundColor: AppTheme.accent,
              radius: 16,
              child: Icon(Icons.assistant, size: 18, color: Colors.white),
            ),
            SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color:
                    message.isUser
                        ? AppTheme.accent.withOpacity(0.7)
                        : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  color: message.isUser ? Colors.white : AppTheme.text,
                ),
              ),
            ),
          ),
          if (message.isUser) ...[
            SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.white.withOpacity(0.2),
              radius: 16,
              child: Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }

  // Build a typing indicator dot with animation
  Widget _buildDot() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 2),
      height: 8,
      width: 8,
      decoration: BoxDecoration(
        color: AppTheme.textSecondary,
        shape: BoxShape.circle,
      ),
    );
  }
}
