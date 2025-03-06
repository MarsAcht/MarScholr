import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SharePage extends StatefulWidget {
  const SharePage({super.key});

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  final List<SharedDocument> _documents = [
    SharedDocument(
      id: '1',
      title: 'Research Paper Draft',
      owner: 'John Doe',
      dateShared: DateTime.now().subtract(const Duration(days: 2)),
      accessLevel: AccessLevel.editor,
      thumbnail: 'RP',
    ),
    SharedDocument(
      id: '2',
      title: 'Thesis Introduction',
      owner: 'Jane Smith',
      dateShared: DateTime.now().subtract(const Duration(days: 5)),
      accessLevel: AccessLevel.viewer,
      thumbnail: 'TI',
    ),
    SharedDocument(
      id: '3',
      title: 'Project Proposal',
      owner: 'Alex Johnson',
      dateShared: DateTime.now().subtract(const Duration(hours: 12)),
      accessLevel: AccessLevel.commenter,
      thumbnail: 'PP',
    ),
    SharedDocument(
      id: '4',
      title: 'Literature Review',
      owner: 'Sarah Williams',
      dateShared: DateTime.now().subtract(const Duration(days: 7)),
      accessLevel: AccessLevel.editor,
      thumbnail: 'LR',
    ),
  ];

  final List<SharedUser> _users = [
    SharedUser(
      id: '1',
      name: 'John Doe',
      email: 'john.doe@example.com',
      avatar: 'JD',
    ),
    SharedUser(
      id: '2',
      name: 'Jane Smith',
      email: 'jane.smith@example.com',
      avatar: 'JS',
    ),
    SharedUser(
      id: '3',
      name: 'Alex Johnson',
      email: 'alex.johnson@example.com',
      avatar: 'AJ',
    ),
    SharedUser(
      id: '4',
      name: 'Sarah Williams',
      email: 'sarah.williams@example.com',
      avatar: 'SW',
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  AccessLevel _selectedAccessLevel = AccessLevel.viewer;
  SharedDocument? _selectedDocument;
  bool _isGeneratingLink = false;
  String? _generatedLink;

  @override
  void dispose() {
    _searchController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Share Documents'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Show search dialog
              showSearch(
                context: context,
                delegate: DocumentSearchDelegate(_documents),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Share new document section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Share a Document',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<SharedDocument>(
                            decoration: const InputDecoration(
                              labelText: 'Select Document',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.file_present),
                            ),
                            value: _selectedDocument,
                            items: _documents.map((document) {
                              return DropdownMenuItem<SharedDocument>(
                                value: document,
                                child: Text(document.title),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedDocument = value;
                                _generatedLink = null;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_selectedDocument != null) ...[
                      const Text(
                        'Share with:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _emailController,
                              decoration: const InputDecoration(
                                labelText: 'Email address',
                                hintText: 'Enter email address',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.email),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          DropdownButton<AccessLevel>(
                            value: _selectedAccessLevel,
                            items: AccessLevel.values.map((level) {
                              return DropdownMenuItem<AccessLevel>(
                                value: level,
                                child: Text(_getAccessLevelText(level)),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedAccessLevel = value;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.person_add),
                            label: const Text('Invite'),
                            onPressed: _emailController.text.isNotEmpty
                                ? () {
                                    // Invite user
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Invitation sent to ${_emailController.text}'),
                                      ),
                                    );
                                    setState(() {
                                      _emailController.clear();
                                    });
                                  }
                                : null,
                          ),
                          const SizedBox(width: 16),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.link),
                            label: const Text('Generate Link'),
                            onPressed: () {
                              setState(() {
                                _isGeneratingLink = true;
                              });

                              // Simulate link generation
                              Future.delayed(const Duration(seconds: 1), () {
                                setState(() {
                                  _generatedLink =
                                      'https://latex-editor.example.com/share/${_selectedDocument!.id}?access=${_selectedAccessLevel.toString().split('.').last}';
                                  _isGeneratingLink = false;
                                });
                              });
                            },
                          ),
                        ],
                      ),
                      if (_isGeneratingLink)
                        const Padding(
                          padding: EdgeInsets.only(top: 16.0),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      if (_generatedLink != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16.0),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _generatedLink!,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy),
                                  onPressed: () {
                                    Clipboard.setData(
                                        ClipboardData(text: _generatedLink!));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Link copied to clipboard'),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Shared with me section
            const Text(
              'Shared with Me',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: isSmallScreen
                  ? ListView.builder(
                      itemCount: _documents.length,
                      itemBuilder: (context, index) {
                        final document = _documents[index];
                        return _buildDocumentListTile(document);
                      },
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 2.5,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: _documents.length,
                      itemBuilder: (context, index) {
                        final document = _documents[index];
                        return _buildDocumentCard(document);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentListTile(SharedDocument document) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(document.thumbnail),
        ),
        title: Text(document.title),
        subtitle: Text('Shared by ${document.owner}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAccessLevelChip(document.accessLevel),
            IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () {
                _showDocumentOptions(document);
              },
            ),
          ],
        ),
        onTap: () {
          Navigator.pushNamed(context, '/review');
        },
      ),
    );
  }

  Widget _buildDocumentCard(SharedDocument document) {
    return Card(
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, '/review');
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    radius: 20,
                    child: Text(document.thumbnail),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          document.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Shared by ${document.owner}',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () {
                      _showDocumentOptions(document);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Shared on ${document.dateShared.day}/${document.dateShared.month}/${document.dateShared.year}',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                  _buildAccessLevelChip(document.accessLevel),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccessLevelChip(AccessLevel level) {
    Color color;
    String text = _getAccessLevelText(level);

    switch (level) {
      case AccessLevel.viewer:
        color = Colors.blue;
        break;
      case AccessLevel.commenter:
        color = Colors.orange;
        break;
      case AccessLevel.editor:
        color = Colors.green;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
        ),
      ),
    );
  }

  String _getAccessLevelText(AccessLevel level) {
    switch (level) {
      case AccessLevel.viewer:
        return 'Viewer';
      case AccessLevel.commenter:
        return 'Commenter';
      case AccessLevel.editor:
        return 'Editor';
    }
  }

  void _showDocumentOptions(SharedDocument document) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.visibility),
            title: const Text('Open'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/review');
            },
          ),
          ListTile(
            leading: const Icon(Icons.link),
            title: const Text('Copy Link'),
            onTap: () {
              Navigator.pop(context);
              Clipboard.setData(ClipboardData(
                  text:
                      'https://latex-editor.example.com/share/${document.id}'));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Link copied to clipboard'),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_add),
            title: const Text('Manage Access'),
            onTap: () {
              Navigator.pop(context);
              _showManageAccessDialog(document);
            },
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Download'),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Downloading ${document.title}...'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showManageAccessDialog(SharedDocument document) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Manage Access - ${document.title}'),
        content: SizedBox(
          width: 400,
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'People with access',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Text(user.avatar),
                      ),
                      title: Text(user.name),
                      subtitle: Text(user.email),
                      trailing: DropdownButton<AccessLevel>(
                        value: AccessLevel.values[index % 3],
                        items: AccessLevel.values.map((level) {
                          return DropdownMenuItem<AccessLevel>(
                            value: level,
                            child: Text(_getAccessLevelText(level)),
                          );
                        }).toList(),
                        onChanged: (value) {
                          // Update access level
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Access settings updated'),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class DocumentSearchDelegate extends SearchDelegate {
  final List<SharedDocument> documents;

  DocumentSearchDelegate(this.documents);

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return buildSuggestions(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = documents.where((document) {
      return document.title.toLowerCase().contains(query.toLowerCase()) ||
          document.owner.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final document = suggestions[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(document.thumbnail),
          ),
          title: Text(document.title),
          subtitle: Text('Shared by ${document.owner}'),
          onTap: () {
            close(context, document);
            Navigator.pushNamed(context, '/review');
          },
        );
      },
    );
  }
}

class SharedDocument {
  final String id;
  final String title;
  final String owner;
  final DateTime dateShared;
  final AccessLevel accessLevel;
  final String thumbnail;

  const SharedDocument({
    required this.id,
    required this.title,
    required this.owner,
    required this.dateShared,
    required this.accessLevel,
    required this.thumbnail,
  });
}

class SharedUser {
  final String id;
  final String name;
  final String email;
  final String avatar;

  const SharedUser({
    required this.id,
    required this.name,
    required this.email,
    required this.avatar,
  });
}

enum AccessLevel {
  viewer,
  commenter,
  editor,
} 