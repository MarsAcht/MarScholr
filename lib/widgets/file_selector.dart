import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:path/path.dart' as path;
import '../models/project.dart';
import '../models/document.dart';
import '../services/file_system_service.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';

// Represents a node in the file tree
class FileTreeNode {
  final String name;
  final String path;
  final bool isDirectory;
  final List<FileTreeNode> children;
  
  FileTreeNode({
    required this.name,
    required this.path,
    required this.isDirectory,
    this.children = const [],
  });
}

class FileSelector extends StatefulWidget {
  final Project project;
  final Function(Document, String) onFileSelected;

  const FileSelector({
    Key? key,
    required this.project,
    required this.onFileSelected,
  }) : super(key: key);

  @override
  State<FileSelector> createState() => _FileSelectorState();
}

class _FileSelectorState extends State<FileSelector> {
  final FileSystemService _fileSystemService = FileSystemService();
  late Future<List<FileSystemEntity>> _filesFuture;
  String? _selectedDocumentId;
  String? _selectedFileName;
  String _searchQuery = '';
  Set<String> _expandedFolders = {};

  @override
  void initState() {
    super.initState();
    _refreshFiles();
  }

  void _refreshFiles() {
    _filesFuture = _getAllProjectFiles();
  }

  Future<List<FileSystemEntity>> _getAllProjectFiles() async {
    final projectDir = Directory(widget.project.id);
    if (await projectDir.exists()) {
      return projectDir
          .list(recursive: true)
          .where(
            (entity) =>
                entity is File &&
                path.extension(entity.path).toLowerCase() == '.tex',
          )
          .toList();
    }
    return [];
  }

  // Build a tree structure from flat file list
  List<FileTreeNode> _buildFileTree(List<FileSystemEntity> files) {
    // Root node
    final root = FileTreeNode(
      name: 'Root',
      path: widget.project.id,
      isDirectory: true,
      children: [],
    );
    
    // Map to store all nodes by their path
    final Map<String, FileTreeNode> nodeMap = {widget.project.id: root};
    
    // Sort files to ensure directories come before their contents
    files.sort((a, b) => a.path.compareTo(b.path));
    
    for (var file in files) {
      if (file is File) {
        // Skip non-matching files if search is active
        if (_searchQuery.isNotEmpty && 
            !path.basename(file.path).toLowerCase().contains(_searchQuery.toLowerCase())) {
          continue;
        }
        
        final filePath = file.path;
        final fileName = path.basename(filePath);
        final dirPath = path.dirname(filePath);
        
        // Ensure all parent directories exist in the tree
        String currentPath = widget.project.id;
        final relativePath = path.relative(dirPath, from: widget.project.id);
        
        if (relativePath != '.') {
          final pathSegments = relativePath.split(path.separator);
          
          for (var segment in pathSegments) {
            final segmentPath = path.join(currentPath, segment);
            
            if (!nodeMap.containsKey(segmentPath)) {
              final parentNode = nodeMap[currentPath]!;
              final newNode = FileTreeNode(
                name: segment,
                path: segmentPath,
                isDirectory: true,
                children: [],
              );
              
              parentNode.children.add(newNode);
              nodeMap[segmentPath] = newNode;
            }
            
            currentPath = segmentPath;
          }
        }
        
        // Add file to its parent directory
        final parentNode = nodeMap[dirPath]!;
        final fileNode = FileTreeNode(
          name: fileName,
          path: filePath,
          isDirectory: false,
        );
        
        parentNode.children.add(fileNode);
      }
    }
    
    // Sort children of each node (directories first, then alphabetically)
    void sortChildren(FileTreeNode node) {
      node.children.sort((a, b) {
        if (a.isDirectory && !b.isDirectory) return -1;
        if (!a.isDirectory && b.isDirectory) return 1;
        return a.name.compareTo(b.name);
      });
      
      for (var child in node.children) {
        if (child.isDirectory) {
          sortChildren(child);
        }
      }
    }
    
    sortChildren(root);
    return root.children;
  }

  // Recursively build widgets for the file tree
  Widget _buildTreeView(List<FileTreeNode> nodes, String parentPath) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: nodes.length,
      itemBuilder: (context, index) {
        final node = nodes[index];
        
        if (node.isDirectory) {
          final isExpanded = _expandedFolders.contains(node.path);
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 4.0),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8.0),
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedFolders.remove(node.path);
                        } else {
                          _expandedFolders.add(node.path);
                        }
                      });
                    },
                    child: ListTile(
                      dense: true,
                      visualDensity: VisualDensity(horizontal: 0, vertical: -2),
                      leading: Icon(
                        isExpanded ? Icons.folder_open : Icons.folder,
                        color: Colors.amber,
                      ),
                      title: Text(
                        node.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      shape: isExpanded 
                          ? RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              side: BorderSide(
                                color: Colors.amber.withOpacity(0.7),
                                width: 1.5,
                              ),
                            )
                          : null,
                      tileColor: isExpanded 
                          ? Colors.amber.withOpacity(0.05) 
                          : null,
                      onTap: null, // Handled by the InkWell
                    ),
                  ),
                ),
              ),
              if (isExpanded && node.children.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 16.0),
                  child: _buildTreeView(node.children, node.path),
                ),
            ],
          );
        } else {
          final fileName = node.name;
          final filePath = node.path;
          final dirPath = parentPath;
          final isSelected = _selectedFileName == fileName && 
                            path.dirname(filePath) == dirPath;
          
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 4.0),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(8.0),
                onTap: () async {
                  // 如果能在项目文档中找到，就直接使用
                  Document? document;
                  for (var doc in widget.project.documents) {
                    // Check if any document ID matches this file
                    if (doc.id == filePath ||
                        (doc.id == path.dirname(filePath) &&
                            doc.files.any(
                              (f) => f.name == fileName,
                            ))) {
                      document = doc;
                      break;
                    }
                  }

                  // 如果找不到，创建一个临时文档对象
                  if (document == null) {
                    final content = await _fileSystemService
                        .readFile(filePath);
                    final stat = await File(filePath).stat();

                    document = Document(
                      id: filePath, // Use full file path as document ID
                      title: path.basenameWithoutExtension(
                        fileName,
                      ),
                      description: 'LaTeX Document',
                      createdAt: stat.changed,
                      lastModified: stat.modified,
                      author: 'User',
                      color: AppTheme.accent,
                      files: [
                        TexFile(
                          name: fileName,
                          content: content,
                          lastModified: stat.modified,
                        ),
                      ],
                      mainFile: fileName,
                      category: 'Document',
                    );
                  }

                  setState(() {
                    _selectedDocumentId = dirPath;
                    _selectedFileName = fileName;
                  });

                  widget.onFileSelected(document, fileName);
                },
                child: ListTile(
                  dense: true,
                  visualDensity: VisualDensity(horizontal: 0, vertical: -2),
                  leading: Icon(
                    Icons.description,
                    color: AppTheme.accent.withValues(alpha: 0.7),
                  ),
                  title: Text(fileName),
                  selected: isSelected,
                  selectedTileColor: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                  shape: isSelected 
                      ? RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 1.5,
                          ),
                        )
                      : null,
                  onTap: null, // Handled by the InkWell
                ),
              ),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(color: AppTheme.appBarLine.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Project title
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: PhysicalModel(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16.0),
              shadowColor: Colors.black,
              elevation: 2.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.0),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[200]!,
                      borderRadius: BorderRadius.circular(16.0),
                      border: Border.all(
                        color: Colors.grey[600]!.withOpacity(0.5),
                        width: 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.project.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.project.description,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Search box
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search files',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // File tree
          Expanded(
            child: FutureBuilder<List<FileSystemEntity>>(
              future: _filesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  );
                }

                final files = snapshot.data ?? [];
                if (files.isEmpty) {
                  return const Center(child: Text('No .tex files found'));
                }

                final treeNodes = _buildFileTree(files);
                
                if (treeNodes.isEmpty && _searchQuery.isNotEmpty) {
                  return Center(child: Text('No files matching "$_searchQuery"'));
                }

                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  margin: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 8.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.0),
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                        child: _buildTreeView(treeNodes, widget.project.id),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom buttons
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('New File'),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('New LaTeX File'),
                        content: TextField(
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: 'Enter file name (without .tex)',
                            labelText: 'File Name',
                          ),
                          onSubmitted: (value) async {
                            if (value.isNotEmpty) {
                              final document = await _fileSystemService
                                  .createDocument(widget.project.id, value);

                              if (document != null && context.mounted) {
                                widget.onFileSelected(
                                  document,
                                  '${value}.tex',
                                );
                                setState(() {
                                  _refreshFiles();
                                  _selectedDocumentId = '.';
                                  _selectedFileName = '${value}.tex';
                                });
                                Navigator.of(context).pop();
                              }
                            }
                          },
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              // Handle creation in onSubmitted
                            },
                            child: const Text('Create'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                  onPressed: () {
                    setState(() {
                      _refreshFiles();
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
