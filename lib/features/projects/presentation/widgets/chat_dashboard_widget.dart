import 'package:app/app/navigation/tab_container.dart';
import 'package:app/features/chat/application/services/chat_history_service.dart';
import 'package:app/features/chat/application/services/chat_service.dart';
import 'package:app/features/chat/domain/models/chat_history.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app/app/app_state.dart';
import 'package:app/features/chat/presentation/pages/chat_page.dart';
import 'package:app/features/chat/presentation/pages/chat_history_page.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

class ChatDashboardWidget extends StatefulWidget {
  const ChatDashboardWidget({super.key});

  @override
  State<ChatDashboardWidget> createState() => _ChatDashboardWidgetState();
}

class _ChatDashboardWidgetState extends State<ChatDashboardWidget> {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(context.radius.l),
        border: Border.all(
          color: Theme.of(context).colorScheme.surfaceContainerHighest
              .withValues(alpha: context.alpha.a20),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(context.radius.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: EdgeInsets.all(context.spacing.m),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Chat with AI Assistant',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => _startNewChat(context),
                    tooltip: 'Start new chat',
                    iconSize: context.sizes.iconS,
                  ),
                ],
              ),
            ),

            // Chat Content
            Expanded(child: _buildChatContent(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildChatContent(BuildContext context) {
    return Row(
      children: [
        // Recent Chats Panel
        Expanded(
          flex: 1,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest
                      .withValues(alpha: context.alpha.a20),
                  width: 1,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.all(context.spacing.m),
                  child: Text(
                    'Recent Chats',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(child: _buildRecentChatsList()),
              ],
            ),
          ),
        ),

        // Chat Interface
        Expanded(flex: 2, child: _buildChatInterface(context)),
      ],
    );
  }

  Widget _buildRecentChatsList() {
    // TODO: Replace with actual chat history data
    List<ChatHistoryEntry> recentChatHistories = [ChatHistoryEntry(id: "3",title:"4",createdAt: DateTime.now(),lastModified: DateTime.now(),messages:[])];
    ChatHistoryService.getChatHistories().then(
      (res) => {
        recentChatHistories = res

      }
    );
    debugPrint("$recentChatHistories");
    final sampleChats = [
      'Project Analysis',
      'Code Review',
      'Documentation Help',
      'Research Questions',
    ];

    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: context.spacing.m),
      itemCount: sampleChats.length,
      separatorBuilder:
          (context, index) => SizedBox(height: context.spacing.xs),
      itemBuilder:
          (context, index) => ListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: context.spacing.s,
              vertical: context.spacing.xs,
            ),
            leading: Icon(
              Icons.chat_bubble_outline,
              size: 20,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
            ),
            title: Text(
              // recentChatHistories[index].title,
              sampleChats[index],
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: context.alpha.a80),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap:
                () => {},
                // _openChat(
                //   recentChatHistories[index].id,
                //   recentChatHistories[index].title,
                // ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(context.radius.m),
            ),
          ),
    );
  }

  Widget _buildChatInterface(BuildContext context) {
    return Column(
      children: [
        // Chat Messages Area
        Expanded(
          child: Container(
            padding: EdgeInsets.all(context.spacing.m),
            child: _buildChatMessages(),
          ),
        ),

        // Input Area
        Container(
          padding: EdgeInsets.all(context.spacing.m),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.surfaceContainerHighest
                    .withValues(alpha: context.alpha.a20),
                width: 1,
              ),
            ),
          ),
          child: _buildChatInput(context),
        ),
      ],
    );
  }

  Widget _buildChatMessages() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 64,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: context.alpha.a30),
          ),
          SizedBox(height: context.spacing.m),
          Text(
            'Start a conversation',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: context.alpha.a50),
            ),
          ),
          SizedBox(height: context.spacing.xs),
          Text(
            'Ask questions about your projects or get help with LaTeX',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: context.alpha.a30),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildChatInput(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: context.spacing.m,
              vertical: context.spacing.s,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest
                  .withValues(alpha: context.alpha.a10),
              borderRadius: BorderRadius.circular(context.radius.xl),
              border: Border.all(
                color: Theme.of(context).colorScheme.surfaceContainerHighest
                    .withValues(alpha: context.alpha.a20),
                width: 1,
              ),
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Type your message...',
                hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: context.alpha.a50),
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              maxLines: 1,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
        SizedBox(width: context.spacing.s),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.send, color: Colors.white),
            onPressed: () => _sendMessage(context),
            tooltip: 'Send message',
          ),
        ),
      ],
    );
  }

  void _startNewChat(BuildContext context) {
    // Navigate to full chat page
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChatPage()),
    );
  }

  // void _openChat(BuildContext context, String chatTitle) {
  //   // Navigate to specific chat
  //   Navigator.push(
  //     context,
  //     MaterialPageRoute(builder: (context) => ChatPage(chatTitle: chatTitle)),
  //   );
  // }
  void _openChat(String chatId, String chatTitle) {
    final scaffoldState = TabContainer.of(context);
    scaffoldState?.openChatTab(chatId, chatTitle);
  }

  void _sendMessage(BuildContext context) {
    // TODO: Implement message sending
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Message sent to AI assistant')));
  }
}
