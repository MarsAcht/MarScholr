import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Show search dialog
              showSearch(
                context: context,
                delegate: MenuSearchDelegate(),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Access',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildShortcutCard(
                      context,
                      'Recent Document',
                      FontAwesomeIcons.fileLines,
                      '/review',
                    ),
                    _buildShortcutCard(
                      context,
                      'New Upload',
                      FontAwesomeIcons.fileArrowUp,
                      '/submit',
                    ),
                    _buildShortcutCard(
                      context,
                      'Chat',
                      FontAwesomeIcons.comments,
                      '/chat',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'All Features',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Determine number of columns based on width
                    int crossAxisCount = constraints.maxWidth > 1200
                        ? 4
                        : constraints.maxWidth > 800
                            ? 3
                            : constraints.maxWidth > 600
                                ? 2
                                : 1;

                    return GridView.count(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 1.5,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      children: [
                        _buildFeatureCard(
                          context,
                          'Document Review',
                          'Review and annotate documents',
                          FontAwesomeIcons.fileLines,
                          '/review',
                        ),
                        _buildFeatureCard(
                          context,
                          'Version History',
                          'View document history and changes',
                          FontAwesomeIcons.clockRotateLeft,
                          '/history',
                        ),
                        _buildFeatureCard(
                          context,
                          'Submit Document',
                          'Upload and submit new documents',
                          FontAwesomeIcons.fileArrowUp,
                          '/submit',
                        ),
                        _buildFeatureCard(
                          context,
                          'Collaboration',
                          'Chat and collaborate in real-time',
                          FontAwesomeIcons.comments,
                          '/chat',
                        ),
                        _buildFeatureCard(
                          context,
                          'Share Documents',
                          'Share documents with others',
                          FontAwesomeIcons.shareNodes,
                          '/share',
                        ),
                        _buildFeatureCard(
                          context,
                          'File Explorer',
                          'Browse your document structure',
                          FontAwesomeIcons.folderTree,
                          '/file-tree',
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShortcutCard(
      BuildContext context, String title, IconData icon, String route) {
    return Card(
      margin: const EdgeInsets.only(right: 16),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24),
              const SizedBox(height: 8),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(BuildContext context, String title, String subtitle,
      IconData icon, String route) {
    return Card(
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MenuSearchDelegate extends SearchDelegate {
  final List<Map<String, dynamic>> menuItems = [
    {
      'title': 'Document Review',
      'route': '/review',
      'icon': FontAwesomeIcons.fileLines,
    },
    {
      'title': 'Version History',
      'route': '/history',
      'icon': FontAwesomeIcons.clockRotateLeft,
    },
    {
      'title': 'Submit Document',
      'route': '/submit',
      'icon': FontAwesomeIcons.fileArrowUp,
    },
    {
      'title': 'Collaboration',
      'route': '/chat',
      'icon': FontAwesomeIcons.comments,
    },
    {
      'title': 'Share Documents',
      'route': '/share',
      'icon': FontAwesomeIcons.shareNodes,
    },
    {
      'title': 'File Explorer',
      'route': '/file-tree',
      'icon': FontAwesomeIcons.folderTree,
    },
  ];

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
    final suggestions = menuItems.where((item) {
      return item['title'].toString().toLowerCase().contains(query.toLowerCase());
    }).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final item = suggestions[index];
        return ListTile(
          leading: Icon(item['icon']),
          title: Text(item['title']),
          onTap: () {
            Navigator.pushNamed(context, item['route']);
          },
        );
      },
    );
  }
} 