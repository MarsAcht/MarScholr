import 'package:flutter/material.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  bool _sidebarExpanded = true;
  int _currentPage = 1;
  final int _totalPages = 5;
  double _zoomLevel = 1.0;
  final List<Comment> _comments = [
    Comment(
      id: '1',
      author: 'John Doe',
      text: 'Please revise this section for clarity.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      position: const Offset(0.3, 0.2),
      resolved: false,
    ),
    Comment(
      id: '2',
      author: 'Jane Smith',
      text: 'This formula needs correction.',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      position: const Offset(0.7, 0.5),
      resolved: true,
    ),
    Comment(
      id: '3',
      author: 'Alex Johnson',
      text: 'Consider adding a reference here.',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      position: const Offset(0.5, 0.8),
      resolved: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Review'),
        actions: [
          IconButton(
            icon: const Icon(Icons.compare_arrows),
            tooltip: 'Compare Versions',
            onPressed: () {
              // Show version comparison dialog
              _showVersionComparisonDialog();
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () {
              Navigator.pushNamed(context, '/share');
            },
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'History',
            onPressed: () {
              Navigator.pushNamed(context, '/history');
            },
          ),
        ],
      ),
      body: Row(
        children: [
          // Sidebar
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: _sidebarExpanded ? 300 : 60,
            child: Card(
              margin: const EdgeInsets.all(0),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              child: Column(
                crossAxisAlignment: _sidebarExpanded
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  ListTile(
                    leading: const Icon(Icons.comment),
                    title: _sidebarExpanded
                        ? const Text('Comments')
                        : const SizedBox.shrink(),
                    trailing: IconButton(
                      icon: Icon(_sidebarExpanded
                          ? Icons.chevron_left
                          : Icons.chevron_right),
                      onPressed: () {
                        setState(() {
                          _sidebarExpanded = !_sidebarExpanded;
                        });
                      },
                    ),
                  ),
                  const Divider(),
                  if (_sidebarExpanded)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search comments...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(vertical: 8.0),
                        ),
                        onChanged: (value) {
                          // Filter comments
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _sidebarExpanded
                        ? ListView.builder(
                            itemCount: _comments.length,
                            itemBuilder: (context, index) {
                              final comment = _comments[index];
                              return CommentTile(
                                comment: comment,
                                onTap: () {
                                  // Highlight comment on document
                                },
                                onResolve: (resolved) {
                                  setState(() {
                                    _comments[index] = comment.copyWith(
                                      resolved: resolved,
                                    );
                                  });
                                },
                              );
                            },
                          )
                        : ListView.builder(
                            itemCount: _comments.length,
                            itemBuilder: (context, index) {
                              final comment = _comments[index];
                              return Tooltip(
                                message: comment.text,
                                child: Icon(
                                  Icons.comment,
                                  color: comment.resolved
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                              );
                            },
                          ),
                  ),
                  const Divider(),
                  if (_sidebarExpanded)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_comment),
                        label: const Text('Add Comment'),
                        onPressed: () {
                          // Add new comment
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(40),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Document viewer
          Expanded(
            child: Column(
              children: [
                // Document toolbar
                Container(
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.zoom_out),
                        onPressed: () {
                          setState(() {
                            _zoomLevel = (_zoomLevel - 0.1).clamp(0.5, 2.0);
                          });
                        },
                      ),
                      Slider(
                        value: _zoomLevel,
                        min: 0.5,
                        max: 2.0,
                        divisions: 15,
                        label: '${(_zoomLevel * 100).round()}%',
                        onChanged: (value) {
                          setState(() {
                            _zoomLevel = value;
                          });
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.zoom_in),
                        onPressed: () {
                          setState(() {
                            _zoomLevel = (_zoomLevel + 0.1).clamp(0.5, 2.0);
                          });
                        },
                      ),
                      const VerticalDivider(),
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios),
                        onPressed: _currentPage > 1
                            ? () {
                                setState(() {
                                  _currentPage--;
                                });
                              }
                            : null,
                      ),
                      Text('$_currentPage / $_totalPages'),
                      IconButton(
                        icon: const Icon(Icons.arrow_forward_ios),
                        onPressed: _currentPage < _totalPages
                            ? () {
                                setState(() {
                                  _currentPage++;
                                });
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
                // Document content
                Expanded(
                  child: Stack(
                    children: [
                      // Document preview (placeholder)
                      Center(
                        child: Transform.scale(
                          scale: _zoomLevel,
                          child: Container(
                            width: 595, // A4 width in points
                            height: 842, // A4 height in points
                            color: Colors.white,
                            margin: const EdgeInsets.all(16),
                            child: Stack(
                              children: [
                                // Document content placeholder
                                const Center(
                                  child: Text(
                                    'Document Preview',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ),
                                // Comment markers
                                for (var comment in _comments)
                                  Positioned(
                                    left: comment.position.dx * 595,
                                    top: comment.position.dy * 842,
                                    child: GestureDetector(
                                      onTap: () {
                                        // Show comment details
                                        _showCommentDialog(comment);
                                      },
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: comment.resolved
                                              ? Colors.green
                                              : Colors.orange,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.comment,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Status bar
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  color: Theme.of(context).colorScheme.surface,
                  child: Row(
                    children: [
                      const Text('Status: '),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8.0, vertical: 4.0),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(4.0),
                        ),
                        child: const Text(
                          'In Review',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      const Spacer(),
                      Text('Last updated: ${DateTime.now().toString().split('.')[0]}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Add new comment at current position
        },
        child: const Icon(Icons.add_comment),
      ),
    );
  }

  void _showCommentDialog(Comment comment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.comment),
            const SizedBox(width: 8),
            const Text('Comment'),
            const Spacer(),
            if (comment.resolved)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: const Text(
                  'Resolved',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'By ${comment.author}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'On ${comment.timestamp.toString().split('.')[0]}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            Text(comment.text),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Add a reply...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Save reply
              Navigator.of(context).pop();
            },
            child: const Text('Reply'),
          ),
        ],
      ),
    );
  }

  void _showVersionComparisonDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Compare Versions'),
        content: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select versions to compare:'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Version A',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (var i = 1; i <= 5; i++)
                          DropdownMenuItem(
                            value: 'v$i',
                            child: Text('Version $i'),
                          ),
                      ],
                      onChanged: (value) {},
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Version B',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (var i = 1; i <= 5; i++)
                          DropdownMenuItem(
                            value: 'v$i',
                            child: Text('Version $i'),
                          ),
                      ],
                      onChanged: (value) {},
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // Compare versions
              Navigator.of(context).pop();
            },
            child: const Text('Compare'),
          ),
        ],
      ),
    );
  }
}

class Comment {
  final String id;
  final String author;
  final String text;
  final DateTime timestamp;
  final Offset position;
  final bool resolved;

  const Comment({
    required this.id,
    required this.author,
    required this.text,
    required this.timestamp,
    required this.position,
    required this.resolved,
  });

  Comment copyWith({
    String? id,
    String? author,
    String? text,
    DateTime? timestamp,
    Offset? position,
    bool? resolved,
  }) {
    return Comment(
      id: id ?? this.id,
      author: author ?? this.author,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      position: position ?? this.position,
      resolved: resolved ?? this.resolved,
    );
  }
}

class CommentTile extends StatelessWidget {
  final Comment comment;
  final VoidCallback onTap;
  final Function(bool) onResolve;

  const CommentTile({
    super.key,
    required this.comment,
    required this.onTap,
    required this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(
                      comment.author.substring(0, 1),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          comment.author,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${comment.timestamp.day}/${comment.timestamp.month}/${comment.timestamp.year} ${comment.timestamp.hour}:${comment.timestamp.minute}',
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
                  ),
                  Switch(
                    value: comment.resolved,
                    onChanged: onResolve,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(comment.text),
            ],
          ),
        ),
      ),
    );
  }
} 