import 'package:flutter/material.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  final List<ChatUser> _users = [
    ChatUser(
      id: '1',
      name: 'John Doe',
      avatar: 'JD',
      status: UserStatus.online,
      lastSeen: DateTime.now(),
    ),
    ChatUser(
      id: '2',
      name: 'Jane Smith',
      avatar: 'JS',
      status: UserStatus.online,
      lastSeen: DateTime.now(),
    ),
    ChatUser(
      id: '3',
      name: 'Alex Johnson',
      avatar: 'AJ',
      status: UserStatus.away,
      lastSeen: DateTime.now().subtract(const Duration(minutes: 15)),
    ),
    ChatUser(
      id: '4',
      name: 'Sarah Williams',
      avatar: 'SW',
      status: UserStatus.offline,
      lastSeen: DateTime.now().subtract(const Duration(hours: 2)),
    ),
  ];

  final ChatUser _currentUser = ChatUser(
    id: '1',
    name: 'John Doe',
    avatar: 'JD',
    status: UserStatus.online,
    lastSeen: DateTime.now(),
  );

  ChatUser? _selectedUser;
  bool _showUserList = true;

  @override
  void initState() {
    super.initState();
    _selectedUser = _users[1]; // Default to first user
    _loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadMessages() {
    // Simulate loading messages
    setState(() {
      _messages.clear();
      _messages.addAll([
        ChatMessage(
          id: '1',
          senderId: _selectedUser!.id,
          text: 'Hi there! How\'s the document coming along?',
          timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
          status: MessageStatus.read,
        ),
        ChatMessage(
          id: '2',
          senderId: _currentUser.id,
          text: 'I\'m making good progress. Just finishing up the introduction section.',
          timestamp: DateTime.now().subtract(const Duration(minutes: 25)),
          status: MessageStatus.read,
        ),
        ChatMessage(
          id: '3',
          senderId: _selectedUser!.id,
          text: 'Great! Do you need any help with the references?',
          timestamp: DateTime.now().subtract(const Duration(minutes: 20)),
          status: MessageStatus.read,
        ),
        ChatMessage(
          id: '4',
          senderId: _currentUser.id,
          text: 'That would be helpful. I\'m struggling with the citation format.',
          timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
          status: MessageStatus.read,
        ),
        ChatMessage(
          id: '5',
          senderId: _selectedUser!.id,
          text: 'No problem. I\'ll send you a template to follow.',
          timestamp: DateTime.now().subtract(const Duration(minutes: 10)),
          status: MessageStatus.read,
        ),
        ChatMessage(
          id: '6',
          senderId: _selectedUser!.id,
          text: 'Here\'s the template for citations. Let me know if you need anything else!',
          timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
          status: MessageStatus.read,
          attachment: MessageAttachment(
            name: 'citation_template.tex',
            type: AttachmentType.file,
            size: '24 KB',
          ),
        ),
      ]);
    });

    // Scroll to bottom after messages load
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final newMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: _currentUser.id,
      text: _messageController.text.trim(),
      timestamp: DateTime.now(),
      status: MessageStatus.sent,
    );

    setState(() {
      _messages.add(newMessage);
      _messageController.clear();
    });

    // Scroll to bottom after sending message
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    // Simulate reply after a delay
    if (_selectedUser != null) {
      Future.delayed(const Duration(seconds: 2), () {
        final replyMessage = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          senderId: _selectedUser!.id,
          text: 'Thanks for the update! Let me know if you need anything else.',
          timestamp: DateTime.now(),
          status: MessageStatus.delivered,
        );

        setState(() {
          _messages.add(replyMessage);
        });

        // Scroll to bottom after receiving reply
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        title: _selectedUser != null && (isSmallScreen || !_showUserList)
            ? Row(
                children: [
                  if (isSmallScreen)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        setState(() {
                          _showUserList = true;
                        });
                      },
                    ),
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(_selectedUser!.avatar),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_selectedUser!.name),
                      Text(
                        _getUserStatusText(_selectedUser!),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : const Text('Chat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Show search dialog
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              // Show more options
            },
          ),
        ],
      ),
      body: Row(
        children: [
          // User list (sidebar)
          if (!isSmallScreen || _showUserList)
            SizedBox(
              width: 300,
              child: Column(
                children: [
                  // Search bar
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search conversations',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 8.0),
                      ),
                      onChanged: (value) {
                        // Filter users
                      },
                    ),
                  ),
                  // User list
                  Expanded(
                    child: ListView.builder(
                      itemCount: _users.length,
                      itemBuilder: (context, index) {
                        final user = _users[index];
                        final isSelected = _selectedUser?.id == user.id;
                        return UserListTile(
                          user: user,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              _selectedUser = user;
                              if (isSmallScreen) {
                                _showUserList = false;
                              }
                            });
                            _loadMessages();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          // Chat area
          if (!isSmallScreen || !_showUserList)
            Expanded(
              child: _selectedUser != null
                  ? Column(
                      children: [
                        // Messages
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final message = _messages[index];
                                final isCurrentUser =
                                    message.senderId == _currentUser.id;
                                return MessageBubble(
                                  message: message,
                                  isCurrentUser: isCurrentUser,
                                  sender: isCurrentUser
                                      ? _currentUser
                                      : _selectedUser!,
                                );
                              },
                            ),
                          ),
                        ),
                        // Message input
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                                offset: const Offset(0, -2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.attach_file),
                                onPressed: () {
                                  // Show attachment options
                                },
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _messageController,
                                  decoration: const InputDecoration(
                                    hintText: 'Type a message',
                                    border: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(20)),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                  ),
                                  onSubmitted: (value) {
                                    _sendMessage();
                                  },
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.send),
                                onPressed: _sendMessage,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const Center(
                      child: Text('Select a conversation to start chatting'),
                    ),
            ),
        ],
      ),
      floatingActionButton: isSmallScreen && _showUserList
          ? FloatingActionButton(
              onPressed: () {
                // Start new conversation
              },
              child: const Icon(Icons.chat),
            )
          : null,
    );
  }

  String _getUserStatusText(ChatUser user) {
    switch (user.status) {
      case UserStatus.online:
        return 'Online';
      case UserStatus.away:
        return 'Away';
      case UserStatus.offline:
        final now = DateTime.now();
        final difference = now.difference(user.lastSeen);
        if (difference.inMinutes < 60) {
          return 'Last seen ${difference.inMinutes} min ago';
        } else if (difference.inHours < 24) {
          return 'Last seen ${difference.inHours} hours ago';
        } else {
          return 'Last seen ${difference.inDays} days ago';
        }
    }
  }
}

class UserListTile extends StatelessWidget {
  final ChatUser user;
  final bool isSelected;
  final VoidCallback onTap;

  const UserListTile({
    super.key,
    required this.user,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Stack(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(user.avatar),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: user.status == UserStatus.online
                    ? Colors.green
                    : user.status == UserStatus.away
                        ? Colors.orange
                        : Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
      title: Text(user.name),
      subtitle: Text(
        user.status == UserStatus.online
            ? 'Online'
            : 'Last seen ${user.lastSeen.hour}:${user.lastSeen.minute}',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
      selected: isSelected,
      selectedTileColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
      onTap: onTap,
    );
  }
}

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isCurrentUser;
  final ChatUser sender;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
    required this.sender,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment:
            isCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isCurrentUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                sender.avatar,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isCurrentUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCurrentUser
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.text,
                        style: TextStyle(
                          color: isCurrentUser
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (message.attachment != null) ...[
                        const SizedBox(height: 8),
                        _buildAttachment(context, message.attachment!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${message.timestamp.hour}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 4),
                      Icon(
                        message.status == MessageStatus.sent
                            ? Icons.check
                            : message.status == MessageStatus.delivered
                                ? Icons.done_all
                                : Icons.done_all,
                        size: 14,
                        color: message.status == MessageStatus.read
                            ? Colors.blue
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (isCurrentUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildAttachment(BuildContext context, MessageAttachment attachment) {
    IconData icon;
    Color color;

    switch (attachment.type) {
      case AttachmentType.image:
        icon = Icons.image;
        color = Colors.blue;
        break;
      case AttachmentType.file:
        icon = Icons.insert_drive_file;
        color = Colors.orange;
        break;
      case AttachmentType.pdf:
        icon = Icons.picture_as_pdf;
        color = Colors.red;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                attachment.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                attachment.size,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.download),
            iconSize: 16,
            onPressed: () {
              // Download attachment
            },
          ),
        ],
      ),
    );
  }
}

class ChatUser {
  final String id;
  final String name;
  final String avatar;
  final UserStatus status;
  final DateTime lastSeen;

  const ChatUser({
    required this.id,
    required this.name,
    required this.avatar,
    required this.status,
    required this.lastSeen,
  });
}

enum UserStatus {
  online,
  away,
  offline,
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final MessageStatus status;
  final MessageAttachment? attachment;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.status,
    this.attachment,
  });
}

enum MessageStatus {
  sent,
  delivered,
  read,
}

class MessageAttachment {
  final String name;
  final AttachmentType type;
  final String size;

  const MessageAttachment({
    required this.name,
    required this.type,
    required this.size,
  });
}

enum AttachmentType {
  image,
  file,
  pdf,
} 