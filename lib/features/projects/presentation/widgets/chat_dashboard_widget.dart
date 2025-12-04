import 'package:app/app/navigation/tab_container.dart';
import 'package:app/features/chat/application/services/chat_history_service.dart';
import 'package:app/features/chat/application/services/chat_service.dart';
import 'package:app/features/chat/application/session/chat_session_manager.dart';
import 'package:app/features/chat/domain/models/chat_history.dart';
import 'package:app/features/chat/presentation/widgets/chat_widget.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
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
  String _currentModel = "no model";
  ChatPage miniChatPage = ChatPage();
  final GlobalKey<ChatWidgetState> _chatKey = GlobalKey<ChatWidgetState>();

  @override
  Widget build(BuildContext context) {
    return
    ClipRRect(
      borderRadius: BorderRadius.circular(context.radius.l),
      child: Container(
        decoration: BoxDecoration(
      border: Border.all(
        width: 1,
        color: Colors.transparent, // Required for gradient border
      ),
      borderRadius: BorderRadius.circular(8),
      gradient:
      RadialGradient
      (colors: [
          Theme.of(context).colorScheme.primary,
          // Colors.blue,
          Colors.transparent],
        center: Alignment.topCenter,
        stops: [0, 1],
        radius: 2
      )
      // LinearGradient(

      //   colors: [Colors.blue, Colors.transparent],
      //   // begin: Alignment.topCenter,
      //   // end: Alignment.bottomCenter,
      //   begin: Alignment.topLeft,
      //   end: Alignment.topRight,
      //   stops: [-0.5, 0.1]
      // ),

        ),

        child: Container(

        decoration: BoxDecoration(
      border: Border.all(
        width: 0,
        color: Colors.transparent, // Required for gradient border
      ),
      borderRadius: BorderRadius.circular(8),
      // gradient:
      // LinearGradient(
      //   colors: [Colors.blue, Colors.purple],
      //   begin: Alignment.topLeft,
      //   end: Alignment.bottomRight,
      // ),
      color: Theme.of(context).colorScheme.surface
        ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(context.radius.l),
              border: Border.all(
                // color: Theme.of(context).colorScheme.surfaceContainerHighest
                //     .withValues(alpha: context.alpha.a20),
                color:Colors.transparent,
                width: 0,

              ),
              gradient:
              LinearGradient(
               begin: Alignment.topLeft,
               end: Alignment.bottomRight,
               colors: [
                 Theme.of(context).colorScheme.primary.withAlpha(20),
                 // Colors.transparent,
                 Colors.purple.withAlpha(20),
               ],
               // The stops are not specified in the CSS, but we can assume they are evenly distributed?
               // However, the CSS `via-transparent` is at the middle? Let's check: `from-brand/5 via-transparent to-purple/5`
               // In CSS, by default, the gradient is evenly distributed. So we can use three stops: 0.0, 0.5, 1.0
               stops: [0.0,  1.0],

            ),),


            child: ClipRRect(
              borderRadius: BorderRadius.circular(context.radius.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Header
                  // Padding(
                  //   padding: EdgeInsets.all(context.spacing.m),
                  //   child: Row(
                  //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  //     children: [
                  //       Text(
                  //         'Chat with AI Assistant',
                  //         style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  //           fontWeight: FontWeight.bold,
                  //         ),
                  //       ),
                  //       IconButton(
                  //         icon: const Icon(Icons.add),
                  //         onPressed: () => _startNewChat(context),
                  //         tooltip: 'Start new chat',
                  //         iconSize: context.sizes.iconS,
                  //       ),
                  //     ],
                  //   ),
                  // ),

                  // Chat Content
                  Expanded(child: _buildChatContent(context)),
                ],
              ),
            ),
          ),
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
                FutureBuilder(
                  future: ChatHistoryService.getChatHistories(),
                  builder: (context, snapshot) {
                    return Expanded(
                      child: _buildRecentChatsList(snapshot.data),
                    );
                  },
                ),
                // Expanded(child: _buildRecentChatsList()),
              ],
            ),
          ),
        ),

        // Chat Interface
        // Expanded(flex: 2, child: _buildChatInterface(context)),
        Expanded(flex: 2,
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
                   child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'AI Assistant',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      Builder(
                        builder: (context) {
                          // Get the text style to calculate proper height
                          final textStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          );

                          // Calculate approximate line height
                          final fontSize = textStyle?.fontSize ?? 14.0;
                          final lineHeight = fontSize * (textStyle?.height ?? 1.2);

                          return SizedBox(
                            height: lineHeight,
                            width: lineHeight,
                            child: IconButton(
                              icon: const Icon(Icons.add),
                              onPressed: () => _startNewChat(context),
                              tooltip: 'Start new chat',
                              padding: EdgeInsets.zero, // Remove default padding
                              constraints: const BoxConstraints(), // Remove minimum constraints
                              iconSize: fontSize * 1.2, // Adjust icon size relative to font
                            ),
                          );
                        },
                      )
                    ],
                  ),
                ),



                Expanded(child: miniChatPage),
              ],
            ),
        )),
      ],
    );
  }

  Widget _buildRecentChatsList(List<ChatHistoryEntry>? recentChatHistories) {
    // TODO: Replace with actual chat history data
    // List<ChatHistoryEntry> recentChatHistories = [
    //   ChatHistoryEntry(
    //     id: "3",
    //     title: "4",
    //     createdAt: DateTime.now(),
    //     lastModified: DateTime.now(),
    //     messages: [],
    //   ),
    // ];
    // ChatHistoryService.getChatHistories().then(
    //   (res) => {recentChatHistories = res},
    // );

    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: context.spacing.m),
      itemCount:
      // sampleChats.length
      recentChatHistories != null ? recentChatHistories.length : 1,
      separatorBuilder:
      (context, index) => SizedBox(height: context.spacing.xs),
      itemBuilder:
      (context, index) =>
      Card(
        color:Theme.of(context).colorScheme.surfaceContainer,
        shape:
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.radius.xl),
          side: BorderSide(
          color: Theme.of(context).colorScheme.surfaceContainerHighest
              .withValues(alpha: context.alpha.a10),
          width: 1,
        ),
      ),
        child: ListTile(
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
            recentChatHistories != null
            ? recentChatHistories[index].title
            : "no chats",
            // sampleChats[index],
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: context.alpha.a80),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap:
          () => {
            _openChat(
              recentChatHistories != null
              ? recentChatHistories[index].id
              : "not found",
              recentChatHistories != null
              ? recentChatHistories[index].title
              : "not found",
            ),
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.radius.m),
          ),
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

  Future<void> _loadModelInfo() async {
    try {
      final settings = await UserSettingsService.loadSettings();
      final modelName =
      settings.siliconflowModel.isEmpty
      ? 'No Model'
      : settings.siliconflowModel;

      setState(() {
          _currentModel = modelName;
      });

      // Update chat widget model if available
      if (_chatKey.currentState != null &&
        settings.siliconflowModel.isNotEmpty) {
        _chatKey.currentState?.updateModelName(settings.siliconflowModel);
      }
    } catch (e) {
      debugPrint('Error loading model info: $e');
    }
  }

  Widget _buildChatWidget() {
    final chatId = DateTime.now().millisecondsSinceEpoch.toString();
    return FutureBuilder(
      future: ChatSessionManager.instance.getOrCreate(chatId ?? ''),
      builder: (context, snapshot) {
        // We still render the widget; ChatWidget will lazily bind to the session when available
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: ChatWidget(
            key: _chatKey,
            useApiService: true,
            chatId: chatId,
            modelName: _currentModel,
          ),
        );
      },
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
    debugPrint("new chat");
    final GlobalKey _chatKey = GlobalKey();
    setState(() {
        miniChatPage =  new ChatPage(key: _chatKey);
        // miniChatPage.chatId = null;
    });
    // Navigate to full chat page
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(builder: (context) => const ChatPage()),
    // );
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
