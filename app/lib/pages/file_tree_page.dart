import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class FileTreePage extends StatefulWidget {
  const FileTreePage({super.key});

  @override
  State<FileTreePage> createState() => _FileTreePageState();
}

class _FileTreePageState extends State<FileTreePage> {
  final List<FileItem> _files = [
    FileItem(
      id: '1',
      name: 'Project',
      type: FileType.folder,
      children: [
        FileItem(
          id: '2',
          name: 'main.tex',
          type: FileType.tex,
        ),
        FileItem(
          id: '3',
          name: 'references.bib',
          type: FileType.bib,
        ),
        FileItem(
          id: '4',
          name: 'figures',
          type: FileType.folder,
          children: [
            FileItem(
              id: '5',
              name: 'figure1.png',
              type: FileType.image,
            ),
            FileItem(
              id: '6',
              name: 'figure2.png',
              type: FileType.image,
            ),
          ],
        ),
        FileItem(
          id: '7',
          name: 'sections',
          type: FileType.folder,
          children: [
            FileItem(
              id: '8',
              name: 'introduction.tex',
              type: FileType.tex,
            ),
            FileItem(
              id: '9',
              name: 'methodology.tex',
              type: FileType.tex,
            ),
            FileItem(
              id: '10',
              name: 'results.tex',
              type: FileType.tex,
            ),
            FileItem(
              id: '11',
              name: 'discussion.tex',
              type: FileType.tex,
            ),
            FileItem(
              id: '12',
              name: 'conclusion.tex',
              type: FileType.tex,
            ),
          ],
        ),
        FileItem(
          id: '13',
          name: 'output.pdf',
          type: FileType.pdf,
        ),
      ],
    ),
  ];

  FileItem? _selectedFile;
  final TextEditingController _searchController = TextEditingController();
  final List<FileItem> _searchResults = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pop();
          },
          tooltip: 'Back',
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search files...',
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  _searchFiles(value);
                },
                autofocus: true,
              )
            : const Text('File Explorer'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchResults.clear();
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              _showAddFileDialog();
            },
          ),
        ],
      ),
      body: Row(
        children: [
          // File tree
          SizedBox(
            width: 300,
            child: Card(
              margin: const EdgeInsets.all(0),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
              child: _isSearching && _searchController.text.isNotEmpty
                  ? _buildSearchResults()
                  : _buildFileTree(),
            ),
          ),
          // File preview
          Expanded(
            child: _selectedFile != null
                ? _buildFilePreview()
                : const Center(
                    child: Text('Select a file to preview'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileTree() {
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        for (var file in _files) _buildFileTreeItem(file, 0),
      ],
    );
  }

  Widget _buildFileTreeItem(FileItem file, int level) {
    final isSelected = _selectedFile?.id == file.id;
    final isFolder = file.type == FileType.folder;
    final isExpanded = file.isExpanded;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              if (isFolder) {
                file.isExpanded = !file.isExpanded;
              } else {
                _selectedFile = file;
              }
            });
          },
          child: Container(
            padding: EdgeInsets.only(
              left: 8.0 + (level * 16.0),
              right: 8.0,
              top: 8.0,
              bottom: 8.0,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                  : null,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Icon(
                  isFolder
                      ? isExpanded
                          ? Icons.folder_open
                          : Icons.folder
                      : _getFileIcon(file.type),
                  color: isFolder
                      ? Colors.amber
                      : _getFileColor(file.type),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    file.name,
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
                if (isFolder)
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                  ),
              ],
            ),
          ),
        ),
        if (isFolder && isExpanded && file.children.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var child in file.children)
                _buildFileTreeItem(child, level + 1),
            ],
          ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final file = _searchResults[index];
        return ListTile(
          leading: Icon(
            file.type == FileType.folder
                ? Icons.folder
                : _getFileIcon(file.type),
            color: file.type == FileType.folder
                ? Colors.amber
                : _getFileColor(file.type),
          ),
          title: Text(file.name),
          subtitle: Text(_getFilePath(file)),
          onTap: () {
            setState(() {
              _selectedFile = file;
              _isSearching = false;
              _searchController.clear();
              _searchResults.clear();
            });
          },
        );
      },
    );
  }

  Widget _buildFilePreview() {
    if (_selectedFile == null) return const SizedBox.shrink();

    switch (_selectedFile!.type) {
      case FileType.tex:
        return _buildTexPreview();
      case FileType.pdf:
        return _buildPdfPreview();
      case FileType.image:
        return _buildImagePreview();
      case FileType.bib:
        return _buildBibPreview();
      default:
        return const Center(
          child: Text('Preview not available for this file type'),
        );
    }
  }

  Widget _buildTexPreview() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getFileIcon(_selectedFile!.type),
                color: _getFileColor(_selectedFile!.type),
              ),
              const SizedBox(width: 8),
              Text(
                _selectedFile!.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit',
                onPressed: () {
                  Navigator.pushNamed(context, '/documents');
                },
              ),
              IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading ${_selectedFile!.name}...'),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                ),
              ),
              child: const SingleChildScrollView(
                child: Text(
                  r'''
\section{Introduction}
\label{sec:introduction}

This is a sample LaTeX document that demonstrates the structure and formatting capabilities of LaTeX. LaTeX is a document preparation system that is widely used for scientific and technical documents.

\subsection{Background}
LaTeX is based on the idea that authors should focus on the content of their document, rather than its appearance. The LaTeX system handles the formatting automatically, based on the structure of the document.

\subsection{Objectives}
The main objectives of this document are:
\begin{itemize}
  \item To demonstrate the basic structure of a LaTeX document
  \item To show how to format text, equations, and references
  \item To provide a template for future documents
\end{itemize}

\section{Methodology}
\label{sec:methodology}

This section describes the methodology used in the study.

\begin{equation}
  E = mc^2
\end{equation}

Where $E$ is energy, $m$ is mass, and $c$ is the speed of light.
''',
                  style: TextStyle(
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfPreview() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getFileIcon(_selectedFile!.type),
                color: _getFileColor(_selectedFile!.type),
              ),
              const SizedBox(width: 8),
              Text(
                _selectedFile!.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.open_in_new),
                tooltip: 'Open',
                onPressed: () {
                  Navigator.pushNamed(context, '/review');
                },
              ),
              IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading ${_selectedFile!.name}...'),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.picture_as_pdf,
                    size: 100,
                    color: Colors.red.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'PDF Preview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.visibility),
                    label: const Text('View PDF'),
                    onPressed: () {
                      Navigator.pushNamed(context, '/review');
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getFileIcon(_selectedFile!.type),
                color: _getFileColor(_selectedFile!.type),
              ),
              const SizedBox(width: 8),
              Text(
                _selectedFile!.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.open_in_new),
                tooltip: 'Open',
                onPressed: () {
                  // Open image in full screen
                },
              ),
              IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading ${_selectedFile!.name}...'),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image,
                    size: 100,
                    color: Colors.blue.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Image Preview',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'This is a placeholder for the image preview',
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBibPreview() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getFileIcon(_selectedFile!.type),
                color: _getFileColor(_selectedFile!.type),
              ),
              const SizedBox(width: 8),
              Text(
                _selectedFile!.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit',
                onPressed: () {
                  // Edit BibTeX file
                },
              ),
              IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloading ${_selectedFile!.name}...'),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                ),
              ),
              child: const SingleChildScrollView(
                child: Text(
                  r'''
@article{einstein1905electrodynamics,
  title={On the electrodynamics of moving bodies},
  author={Einstein, Albert},
  journal={Annalen der Physik},
  volume={17},
  number={10},
  pages={891--921},
  year={1905},
  publisher={Wiley Online Library}
}

@book{knuth1984texbook,
  title={The TeXbook},
  author={Knuth, Donald Ervin and Bibby, Duane},
  volume={3},
  year={1984},
  publisher={Addison-Wesley Reading}
}

@inproceedings{lamport1994latex,
  title={LATEX: a document preparation system},
  author={Lamport, Leslie},
  booktitle={Proceedings of the 11th annual international conference on Systems documentation},
  pages={185--186},
  year={1994},
  organization={ACM}
}

@misc{latex2e,
  title={LATEX2e: An unofficial reference manual},
  author={Fairbairns, Robin},
  year={2014},
  publisher={Comprehensive TeX Archive Network}
}
''',
                  style: TextStyle(
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _searchFiles(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults.clear();
      });
      return;
    }

    final results = <FileItem>[];
    void searchInFolder(List<FileItem> files) {
      for (var file in files) {
        if (file.name.toLowerCase().contains(query.toLowerCase())) {
          results.add(file);
        }
        if (file.type == FileType.folder) {
          searchInFolder(file.children);
        }
      }
    }

    searchInFolder(_files);

    setState(() {
      _searchResults.clear();
      _searchResults.addAll(results);
    });
  }

  String _getFilePath(FileItem file) {
    String path = '';
    FileItem? parent = _findParent(_files, file);
    while (parent != null) {
      path = '${parent.name}/$path';
      parent = _findParent(_files, parent);
    }
    return path;
  }

  FileItem? _findParent(List<FileItem> files, FileItem target) {
    for (var file in files) {
      if (file.children.contains(target)) {
        return file;
      }
      if (file.type == FileType.folder) {
        final parent = _findParent(file.children, target);
        if (parent != null) {
          return parent;
        }
      }
    }
    return null;
  }

  IconData _getFileIcon(FileType type) {
    switch (type) {
      case FileType.folder:
        return Icons.folder;
      case FileType.tex:
        return FontAwesomeIcons.fileCode;
      case FileType.pdf:
        return FontAwesomeIcons.filePdf;
      case FileType.image:
        return FontAwesomeIcons.fileImage;
      case FileType.bib:
        return FontAwesomeIcons.book;
    }
  }

  Color _getFileColor(FileType type) {
    switch (type) {
      case FileType.folder:
        return Colors.amber;
      case FileType.tex:
        return Colors.blue;
      case FileType.pdf:
        return Colors.red;
      case FileType.image:
        return Colors.green;
      case FileType.bib:
        return Colors.purple;
    }
  }

  void _showAddFileDialog() {
    final TextEditingController nameController = TextEditingController();
    FileType selectedType = FileType.tex;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New File'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'File Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<FileType>(
              decoration: const InputDecoration(
                labelText: 'File Type',
                border: OutlineInputBorder(),
              ),
              value: selectedType,
              items: FileType.values.map((type) {
                return DropdownMenuItem<FileType>(
                  value: type,
                  child: Row(
                    children: [
                      Icon(
                        type == FileType.folder
                            ? Icons.folder
                            : _getFileIcon(type),
                        color: type == FileType.folder
                            ? Colors.amber
                            : _getFileColor(type),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(_getFileTypeName(type)),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  selectedType = value;
                }
              },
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
              if (nameController.text.isNotEmpty) {
                // Add new file
                final newFile = FileItem(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  type: selectedType,
                );
                setState(() {
                  _files[0].children.add(newFile);
                });
                Navigator.of(context).pop();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  String _getFileTypeName(FileType type) {
    switch (type) {
      case FileType.folder:
        return 'Folder';
      case FileType.tex:
        return 'LaTeX (.tex)';
      case FileType.pdf:
        return 'PDF (.pdf)';
      case FileType.image:
        return 'Image (.png, .jpg)';
      case FileType.bib:
        return 'BibTeX (.bib)';
    }
  }
}

class FileItem {
  final String id;
  final String name;
  final FileType type;
  final List<FileItem> children;
  bool isExpanded;

  FileItem({
    required this.id,
    required this.name,
    required this.type,
    this.children = const [],
    this.isExpanded = false,
  });
}

enum FileType {
  folder,
  tex,
  pdf,
  image,
  bib,
} 