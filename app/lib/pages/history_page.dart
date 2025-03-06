import 'package:flutter/material.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final List<DocumentVersion> _versions = [
    DocumentVersion(
      id: 'v5',
      author: 'John Doe',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      changes: 'Fixed formatting issues in section 3.',
      status: 'Current',
    ),
    DocumentVersion(
      id: 'v4',
      author: 'Jane Smith',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      changes: 'Updated references and citations.',
      status: 'Approved',
    ),
    DocumentVersion(
      id: 'v3',
      author: 'Alex Johnson',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      changes: 'Added new section on methodology.',
      status: 'Approved',
    ),
    DocumentVersion(
      id: 'v2',
      author: 'Sarah Williams',
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
      changes: 'Initial draft with abstract and introduction.',
      status: 'Approved',
    ),
    DocumentVersion(
      id: 'v1',
      author: 'Sarah Williams',
      timestamp: DateTime.now().subtract(const Duration(days: 7)),
      changes: 'Created document structure.',
      status: 'Approved',
    ),
  ];

  DocumentVersion? _selectedVersionA;
  DocumentVersion? _selectedVersionB;
  bool _showDiff = false;

  @override
  void initState() {
    super.initState();
    if (_versions.length >= 2) {
      _selectedVersionA = _versions[0]; // Latest version
      _selectedVersionB = _versions[1]; // Previous version
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Version History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () {
              Navigator.pushNamed(context, '/share');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Version comparison controls
          Container(
            padding: const EdgeInsets.all(16),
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
                Expanded(
                  child: DropdownButtonFormField<DocumentVersion>(
                    decoration: const InputDecoration(
                      labelText: 'Version A',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    value: _selectedVersionA,
                    items: _versions.map((version) {
                      return DropdownMenuItem<DocumentVersion>(
                        value: version,
                        child: Text('${version.id} (${version.author})'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedVersionA = value;
                        _showDiff = false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<DocumentVersion>(
                    decoration: const InputDecoration(
                      labelText: 'Version B',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    value: _selectedVersionB,
                    items: _versions.map((version) {
                      return DropdownMenuItem<DocumentVersion>(
                        value: version,
                        child: Text('${version.id} (${version.author})'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedVersionB = value;
                        _showDiff = false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Compare'),
                  onPressed: _selectedVersionA != null && _selectedVersionB != null
                      ? () {
                          setState(() {
                            _showDiff = true;
                          });
                        }
                      : null,
                ),
              ],
            ),
          ),
          // Main content area
          Expanded(
            child: Row(
              children: [
                // Timeline view
                SizedBox(
                  width: 300,
                  child: Card(
                    margin: const EdgeInsets.all(0),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            'Version Timeline',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Divider(),
                        Expanded(
                          child: ListView.builder(
                            itemCount: _versions.length,
                            itemBuilder: (context, index) {
                              final version = _versions[index];
                              final isSelected = version == _selectedVersionA ||
                                  version == _selectedVersionB;
                              return VersionTile(
                                version: version,
                                isSelected: isSelected,
                                onTap: () {
                                  if (_selectedVersionA == version) {
                                    setState(() {
                                      _selectedVersionA = null;
                                    });
                                  } else if (_selectedVersionB == version) {
                                    setState(() {
                                      _selectedVersionB = null;
                                    });
                                  } else if (_selectedVersionA == null) {
                                    setState(() {
                                      _selectedVersionA = version;
                                    });
                                  } else if (_selectedVersionB == null) {
                                    setState(() {
                                      _selectedVersionB = version;
                                    });
                                  } else {
                                    // Both are already selected, replace the first one
                                    setState(() {
                                      _selectedVersionA = version;
                                    });
                                  }
                                  _showDiff = false;
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Diff view
                Expanded(
                  child: _showDiff && _selectedVersionA != null && _selectedVersionB != null
                      ? _buildDiffView(_selectedVersionA!, _selectedVersionB!)
                      : const Center(
                          child: Text(
                            'Select two versions and click Compare to view differences',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiffView(DocumentVersion versionA, DocumentVersion versionB) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comparing ${versionA.id} and ${versionB.id}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${versionA.id} by ${versionA.author}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      Text(
                        'On ${versionA.timestamp.toString().split('.')[0]}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${versionB.id} by ${versionB.author}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'On ${versionB.timestamp.toString().split('.')[0]}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Changes:',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ListView(
                children: [
                  // Sample diff content
                  _buildDiffLine(
                    'Title: LaTeX Document',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'Author: ${versionA.author}',
                    DiffType.removed,
                  ),
                  _buildDiffLine(
                    'Author: ${versionB.author}',
                    DiffType.added,
                  ),
                  _buildDiffLine(
                    'Date: ${versionA.timestamp.toString().split(' ')[0]}',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'Abstract: This document demonstrates the capabilities...',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'Section 1: Introduction to the topic with background information.',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'Section 2: Literature review covering previous research.',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'Section 3: Methodology using standard approaches.',
                    DiffType.removed,
                  ),
                  _buildDiffLine(
                    'Section 3: Methodology using advanced statistical analysis.',
                    DiffType.added,
                  ),
                  _buildDiffLine(
                    'Section 4: Results and discussion.',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'Section 5: Conclusion and future work.',
                    DiffType.unchanged,
                  ),
                  _buildDiffLine(
                    'References: [1] Smith et al. (2020)',
                    DiffType.removed,
                  ),
                  _buildDiffLine(
                    'References: [1] Smith et al. (2020), [2] Johnson (2022)',
                    DiffType.added,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.restore),
                label: const Text('Restore This Version'),
                onPressed: () {
                  // Restore selected version
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Restored to version ${versionB.id}'),
                    ),
                  );
                },
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.download),
                label: const Text('Download This Version'),
                onPressed: () {
                  // Download selected version
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading version ${versionB.id}...'),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiffLine(String text, DiffType type) {
    Color backgroundColor;
    Color textColor = Colors.black;

    switch (type) {
      case DiffType.added:
        backgroundColor = Colors.green.withValues(alpha: 0.1);
        textColor = Colors.green.shade800;
        break;
      case DiffType.removed:
        backgroundColor = Colors.red.withValues(alpha: 0.1);
        textColor = Colors.red.shade800;
        break;
      case DiffType.unchanged:
        backgroundColor = Colors.transparent;
        textColor = Colors.black87;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        children: [
          if (type == DiffType.added)
            const Icon(Icons.add, size: 16, color: Colors.green)
          else if (type == DiffType.removed)
            const Icon(Icons.remove, size: 16, color: Colors.red)
          else
            const SizedBox(width: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: textColor,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum DiffType {
  added,
  removed,
  unchanged,
}

class DocumentVersion {
  final String id;
  final String author;
  final DateTime timestamp;
  final String changes;
  final String status;

  const DocumentVersion({
    required this.id,
    required this.author,
    required this.timestamp,
    required this.changes,
    required this.status,
  });
}

class VersionTile extends StatelessWidget {
  final DocumentVersion version;
  final bool isSelected;
  final VoidCallback onTap;

  const VersionTile({
    super.key,
    required this.version,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: isSelected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
          : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 60,
                decoration: BoxDecoration(
                  color: version.status == 'Current'
                      ? Colors.green
                      : Colors.blue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          version.id,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: version.status == 'Current'
                                ? Colors.green
                                : Colors.blue,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            version.status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'By ${version.author} on ${version.timestamp.day}/${version.timestamp.month}/${version.timestamp.year}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      version.changes,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
            ],
          ),
        ),
      ),
    );
  }
} 