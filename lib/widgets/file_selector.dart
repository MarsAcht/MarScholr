import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';
import 'package:flutter_fancy_tree_view/flutter_fancy_tree_view.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../services/file_system_service.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';

/// Represents a node in the file tree
class FileTreeNode {
  FileTreeNode({
    required this.name,
    required this.path,
    required this.isDirectory,
    List<FileTreeNode>? children,
  }) : children = children ?? [];

  final String name;
  final String path;
  final bool isDirectory;
  final List<FileTreeNode> children;
  FileTreeNode? parent;

  void addChild(FileTreeNode child) {
    children.add(child);
    child.parent = this;
  }
}

/// Data class to represent a draggable file
class DragFileData {
  final FileTreeNode node;
  final String sourceDirectoryPath;
  
  DragFileData({
    required this.node, 
    required this.sourceDirectoryPath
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
  Future<FileTreeNode>? _rootFuture;
  TreeController<FileTreeNode>? _treeController;
  String? _selectedDocumentId;
  String? _selectedFileName;
  String _searchQuery = '';
  
  // Track expanded nodes separately
  final Set<String> _expandedPaths = {};
  
  @override
  void initState() {
    super.initState();
    _treeController = TreeController<FileTreeNode>(
      roots: [],  // Empty initially, will be populated with [root] later
      childrenProvider: (node) => node.children,
      parentProvider: (node) => node.parent,
    );
    _refreshFiles();
  }
  
  //----------------------------------------------------------------------------
  // File System Operations
  //----------------------------------------------------------------------------
  
  /// Refreshes the tree controller with updated file data
  void _refreshFiles() {
    // Save current expanded paths
    final expandedPathsCopy = Set<String>.from(_expandedPaths);
    
    setState(() {
      _rootFuture = _loadProjectFiles(previousExpandedPaths: expandedPathsCopy);
    });
  }

  /// Loads all .tex files from the project directory and builds the tree
  Future<FileTreeNode> _loadProjectFiles({Set<String>? previousExpandedPaths}) async {
    final projectDir = Directory(widget.project.id);
    final root = FileTreeNode(
      name: path.basename(widget.project.id),
      path: widget.project.id,
      isDirectory: true,
    );
    
    // Clear the expanded paths if not preserving
    if (previousExpandedPaths == null) {
      _expandedPaths.clear();
    }
    
    try {
      if (await projectDir.exists()) {
        final allEntities = await projectDir
            .list(recursive: true)
            .where((entity) => 
                entity is File && 
                path.extension(entity.path).toLowerCase() == '.tex' ||
                entity is Directory)
            .toList();
        
        // Sort to ensure directories come first
        allEntities.sort((a, b) {
          final aIsDir = a is Directory;
          final bIsDir = b is Directory;
          if (aIsDir && !bIsDir) return -1;
          if (!aIsDir && bIsDir) return 1;
          return a.path.compareTo(b.path);
        });
        
        // Create a lookup map to quickly find parent nodes
        final Map<String, FileTreeNode> nodeMap = {widget.project.id: root};
        
        // Process each entity
        for (var entity in allEntities) {
          final entityPath = entity.path;
          final entityName = path.basename(entityPath);
          final parentPath = path.dirname(entityPath);
          
          // Skip files that don't match the search query (if any)
          if (_searchQuery.isNotEmpty && 
              !entityName.toLowerCase().contains(_searchQuery.toLowerCase())) {
            continue;
          }
          
          // Create node for the entity
          final node = FileTreeNode(
            name: entityName,
            path: entityPath,
            isDirectory: entity is Directory,
          );
          
          // Ensure parent path exists in the map
          if (!nodeMap.containsKey(parentPath)) {
            // Create parent directories if they don't exist in the tree
            String currentPath = widget.project.id;
            final relativePath = path.relative(parentPath, from: widget.project.id);
            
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
                  );
                  
                  parentNode.addChild(newNode);
                  nodeMap[segmentPath] = newNode;
                }
                
                currentPath = segmentPath;
              }
            }
          }
          
          // Add the node to its parent
          final parentNode = nodeMap[parentPath]!;
          parentNode.addChild(node);
          nodeMap[entityPath] = node;
        }
      }
    } catch (e) {
      debugPrint('Error loading project files: $e');
    }
    
    // Update the tree controller with the new data
    if (mounted) {
      setState(() {
        // Use root as the only tree root instead of using root.children
        _treeController = TreeController<FileTreeNode>(
          roots: [root],
          childrenProvider: (node) => node.children,
          parentProvider: (node) => node.parent,
        );
        
        // Auto-expand the root node
        if (_treeController != null && !_expandedPaths.contains(root.path)) {
          _expandedPaths.add(root.path);
          _treeController!.setExpansionState(root, true);
        }
        
        // Restore previously expanded paths if provided
        if (previousExpandedPaths != null) {
          _expandedPaths.clear();
          _expandedPaths.addAll(previousExpandedPaths);
          _expandedPaths.add(root.path); // Always add root path to expanded paths
          
          // Apply expansion state to the new tree controller
          _applyExpandedPaths();
        }
      });
    }
    
    return root;
  }
  
  /// Apply the expanded paths to the tree controller
  void _applyExpandedPaths() {
    if (_treeController == null) return;
    
    // Function to recursively find and expand nodes
    void expandNodes(List<FileTreeNode> nodes) {
      for (final node in nodes) {
        if (node.isDirectory && _expandedPaths.contains(node.path)) {
          _treeController!.setExpansionState(node, true);
        }
        if (node.isDirectory && node.children.isNotEmpty) {
          expandNodes(node.children.toList());
        }
      }
    }
    
    // Start from root nodes
    expandNodes(_treeController!.roots.toList());
  }
  
  /// Move a file from one directory to another
  Future<void> _moveFile(FileTreeNode node, FileTreeNode targetNode) async {
    if (!targetNode.isDirectory) return;
    
    final sourcePath = node.path;
    final targetDir = targetNode.path;
    
    // Check if paths are the same
    if (path.dirname(sourcePath) == targetDir) {
      debugPrint('File is already in the target directory, no need to move');
      return;
    }
    
    // Use the FileSystemService to handle the file move operation
    try {
      final response = await _fileSystemService.moveFile(
        sourcePath: sourcePath,
        targetDirPath: targetDir,
        overwrite: false,
      );
      
      _handleMoveFileResponse(response, node.name, sourcePath, targetDir);
    } catch (e) {
      debugPrint('Error moving file: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error moving file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  /// Handle response from move file operation
  void _handleMoveFileResponse(MoveFileResponse response, String fileName, String sourcePath, String targetDir) {
    // Make sure the widget is still mounted before showing UI
    if (!mounted) return;
    
    switch (response.result) {
      case MoveFileResult.success:
        // Refresh the file tree
        _refreshFiles();
        
        // Show a success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message!),
            backgroundColor: Colors.green,
          ),
        );
        break;
        
      case MoveFileResult.fileNotExists:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message!),
            backgroundColor: Colors.red,
          ),
        );
        break;
        
      case MoveFileResult.targetFileAlreadyExists:
        _handleFileExists(fileName, sourcePath, targetDir);
        break;
        
      case MoveFileResult.error:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message!),
            backgroundColor: Colors.red,
          ),
        );
        break;
    }
  }
  
  /// Handle case when file already exists at destination
  Future<void> _handleFileExists(String fileName, String sourcePath, String targetDir) async {
    if (!mounted) return;
    
    // Prompt user for confirmation to overwrite
    final shouldOverwrite = await _confirmOverwriteFile(fileName);
    if (shouldOverwrite) {
      // Retry with overwrite flag set to true
      final overwriteResponse = await _fileSystemService.moveFile(
        sourcePath: sourcePath,
        targetDirPath: targetDir,
        overwrite: true,
      );
      
      if (overwriteResponse.isSuccess) {
        _refreshFiles();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(overwriteResponse.message!),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(overwriteResponse.message!),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  /// Deletes a file and updates the state
  Future<void> _deleteFile(FileTreeNode node) async {
    final filePath = node.path;
    final fileName = node.name;
    
    // Check if this is the currently selected file
    final isSelectedFile = _selectedFileName == fileName && 
                         path.dirname(filePath) == _selectedDocumentId;
    
    // Delete the file
    final success = await _fileSystemService.deleteFile(filePath);
    
    if (!success || !mounted) return;
    
    // Update app state if the deleted file was selected
    if (isSelectedFile) {
      final appState = Provider.of<AppState>(context, listen: false);
      
      // Clear the current document if it's the one being deleted
      if (appState.currentTexFile == fileName) {
        // Reset the editor state instead of trying to set null document
        final newEditor = appState.editor.copyWith(
          content: '',
          currentFile: '',
          cursor: CursorPosition(line: 0, column: 0),
        );
        appState.updateEditor(newEditor);
      }
    }
    
    // Save current expanded paths before refreshing
    final expandedPathsCopy = Set<String>.from(_expandedPaths);
    
    // Refresh the file list
    setState(() {
      _rootFuture = _loadProjectFiles(previousExpandedPaths: expandedPathsCopy);
      
      // Clear selection if the deleted file was selected
      if (isSelectedFile) {
        _selectedDocumentId = null;
        _selectedFileName = null;
      }
    });
    
    // Show a confirmation message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File "${node.name}" deleted'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// Creates a new file and updates the state to display it
  Future<void> _createNewFile(String fileName) async {
    if (fileName.isEmpty) return;
    
    final document = await _fileSystemService.createDocument(widget.project.id, fileName);
    if (document == null || !mounted) return;
    
    // Save current expanded paths before refreshing
    final expandedPathsCopy = Set<String>.from(_expandedPaths);
    
    // Update local state
    setState(() {
      _rootFuture = _loadProjectFiles(previousExpandedPaths: expandedPathsCopy);
      _selectedDocumentId = document.id;
      _selectedFileName = '${fileName}.tex';
    });
    
    // Update app state
    await _updateAppStateWithNewFile(document, fileName);
    
    Navigator.of(context).pop();
  }
  
  /// Handles file selection from the tree view
  Future<void> _handleFileSelection(FileTreeNode node) async {
    if (node.isDirectory && _treeController != null) {
      // Toggle expansion state in our tracking set
      setState(() {
        if (_expandedPaths.contains(node.path)) {
          _expandedPaths.remove(node.path);
        } else {
          _expandedPaths.add(node.path);
        }
      });
      _treeController!.toggleExpansion(node);
      return;
    }
    
    final fileName = node.name;
    final filePath = node.path;
    
    // Find existing document or create a new one
    Document? document = await _findOrCreateDocument(filePath, fileName);
    if (document == null) return;
    
    setState(() {
      _selectedDocumentId = path.dirname(filePath);
      _selectedFileName = fileName;
    });

    widget.onFileSelected(document, fileName);
  }
  
  //----------------------------------------------------------------------------
  // UI Helpers and Dialogs
  //----------------------------------------------------------------------------

  /// Shows a dialog to create a new file
  void _showCreateFileDialog() {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New LaTeX File'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter file name (without .tex)',
            labelText: 'File Name',
          ),
          onSubmitted: (value) => _createNewFile(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _createNewFile(textController.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  /// Confirm whether to overwrite an existing file
  Future<bool> _confirmOverwriteFile(String fileName) async {
    if (!mounted) return false;
    
    bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File Already Exists'),
        content: Text('A file named "$fileName" already exists in the destination folder. Do you want to replace it?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    
    return result ?? false;
  }
  
  /// Shows a confirmation dialog for file deletion
  void _confirmDeleteFile(FileTreeNode node) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete File'),
        content: Text('Are you sure you want to delete "${node.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              _deleteFile(node);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
  
  /// Shows a context menu for a file
  void _showFileContextMenu(FileTreeNode node, BuildContext context) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu(
      context: context,
      position: position,
      items: [
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: const [
              Icon(Icons.delete, color: Colors.red, size: 20),
              SizedBox(width: 8),
              Text('Delete'),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == 'delete') {
        _confirmDeleteFile(node);
      }
    });
  }

  /// Updates the app state with the newly created file
  Future<void> _updateAppStateWithNewFile(Document document, String fileName) async {
    final appState = Provider.of<AppState>(context, listen: false);
      
    // Reload the project to include the new file
    final updatedProject = await _fileSystemService.getProjectById(widget.project.id);
    if (updatedProject != null) {
      await appState.setCurrentProject(updatedProject);
    }
    
    // Set the current document
    await appState.setCurrentDocument(document.id, texFile: '${fileName}.tex');
    
    // Notify parent through callback
    widget.onFileSelected(document, '${fileName}.tex');
  }
  
  /// Finds an existing document or creates a temporary one
  Future<Document?> _findOrCreateDocument(String filePath, String fileName) async {
    // Look for the document in the project's document list
    for (var doc in widget.project.documents) {
      if (doc.id == filePath ||
          (doc.id == path.dirname(filePath) &&
              doc.files.any((f) => f.name == fileName))) {
        return doc;
      }
    }
    
    // Create a temporary document
    try {
      final content = await _fileSystemService.readFile(filePath);
      final stat = await File(filePath).stat();

      return Document(
        id: filePath, // Use full file path as document ID
        title: path.basenameWithoutExtension(fileName),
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
    } catch (e) {
      debugPrint('Error creating document: $e');
      return null;
    }
  }

  //----------------------------------------------------------------------------
  // Widget Building
  //----------------------------------------------------------------------------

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
          _buildSearchBox(),
          _buildFileList(),
          _buildBottomButtons(),
        ],
      ),
    );
  }
  
  /// Builds the search box at the top
  Widget _buildSearchBox() {
    return Padding(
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
          // Save current expanded paths before refreshing for search
          final expandedPathsCopy = Set<String>.from(_expandedPaths);
          
          setState(() {
            _searchQuery = value;
            _rootFuture = _loadProjectFiles(previousExpandedPaths: expandedPathsCopy);
          });
        },
      ),
    );
  }
  
  /// Builds the file list using FutureBuilder and TreeView
  Widget _buildFileList() {
    // If we don't have a future yet, create a placeholder root
    if (_rootFuture == null) {
      final root = FileTreeNode(
        name: path.basename(widget.project.id),
        path: widget.project.id,
        isDirectory: true,
      );
      _rootFuture = Future.value(root);
      
      // Initialize the tree controller with the root node
      if (_treeController == null || _treeController!.roots.isEmpty) {
        _treeController = TreeController<FileTreeNode>(
          roots: [root],  // Use root as the only tree root
          childrenProvider: (node) => node.children,
          parentProvider: (node) => node.parent,
        );
        
        // Auto-expand the root node
        if (!_expandedPaths.contains(root.path)) {
          _expandedPaths.add(root.path);
          _treeController!.setExpansionState(root, true);
        }
      }
    }
    
    // Create a custom indent guide configuration
    final customIndentGuide = IndentGuide.connectingLines(
      // Set the indent per level (default is 40.0)
      indent: 22.0,
      // Set the line origin (0.0 = start, 0.5 = center, 1.0 = end)
      origin: 0.5, 
      color: Theme.of(context).colorScheme.outlineVariant,
      thickness: 1.2,
      // roundCorners: true,
    );
    
    return Expanded(
      child: FutureBuilder<FileTreeNode>(
        future: _rootFuture,
        builder: (context, snapshot) {
          // If still loading, show progress indicator
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            debugPrint('Error loading file tree: ${snapshot.error}');
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Error loading files',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _refreshFiles,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final root = snapshot.data;
          if (root == null || root.children.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No .tex files found'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _showCreateFileDialog(),
                    child: const Text('Create File'),
                  ),
                ],
              ),
            );
          }

          // Safety check for the tree controller
          if (_treeController == null) {
            // Re-initialize controller if it's somehow null
            _treeController = TreeController<FileTreeNode>(
              roots: [root],  // Use root as the only tree root
              childrenProvider: (node) => node.children,
              parentProvider: (node) => node.parent,
            );
            
            // Auto-expand the root node
            if (!_expandedPaths.contains(root.path)) {
              _expandedPaths.add(root.path);
              _treeController!.setExpansionState(root, true);
            }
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
              child: TreeView<FileTreeNode>(
                treeController: _treeController!,
                nodeBuilder: (context, entry) {
                  final node = entry.node;
                  final isSelected = !node.isDirectory && 
                                  _selectedFileName == node.name && 
                                  path.dirname(node.path) == _selectedDocumentId;
                                  
                  return TreeDragTarget<FileTreeNode>(
                    node: node,
                    onNodeAccepted: (details) {
                      // Only allow dropping on directories
                      if (node.isDirectory) {
                        // Remember expansion state before moving the file
                        final wasExpanded = _expandedPaths.contains(node.path);
                        
                        // Move the file
                        _moveFile(details.draggedNode, node).then((_) {
                          // Restore the original expansion state if needed
                          if (_treeController != null && mounted) {
                            // Let the tree rebuild first
                            Future.delayed(Duration(milliseconds: 50), () {
                              if (mounted) {
                                // Update the expansion state in the tree if our tracking shows it should be expanded
                                if (wasExpanded && !_expandedPaths.contains(node.path)) {
                                  setState(() {
                                    _expandedPaths.add(node.path);
                                    _treeController!.setExpansionState(node, true);
                                  });
                                } else if (!wasExpanded && _expandedPaths.contains(node.path)) {
                                  setState(() {
                                    _expandedPaths.remove(node.path);
                                    _treeController!.setExpansionState(node, false);
                                  });
                                }
                              }
                            });
                          }
                        });
                      }
                    },
                    builder: (context, details) {
                      final isDropTarget = details != null;
                      
                      // Don't allow dropping on self or non-directories
                      final canAcceptDrop = node.isDirectory && 
                                          details?.draggedNode.path != node.path &&
                                          path.dirname(details?.draggedNode.path ?? '') != node.path;
                                          
                      final highlightColor = isDropTarget && canAcceptDrop
                          ? Colors.green.withOpacity(0.3)
                          : Colors.transparent;
                                        
                      Widget content = Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected 
                                ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3)
                                : isDropTarget && canAcceptDrop
                                    ? highlightColor
                                    : null,
                            borderRadius: BorderRadius.circular(8.0),
                            border: isSelected 
                                ? Border.all(
                                    color: Theme.of(context).colorScheme.primary,
                                    width: 1.5,
                                  )
                                : isDropTarget && canAcceptDrop
                                    ? Border.all(
                                        color: Colors.green,
                                        width: 1.5,
                                      )
                                    : null,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8.0),
                            onTap: () => _handleFileSelection(node),
                            onLongPress: node.isDirectory ? null : () => _showFileContextMenu(node, context),
                            onSecondaryTap: node.isDirectory ? null : () => _showFileContextMenu(node, context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                              child: Row(
                                children: [
                                  if (node.isDirectory)
                                    Icon(
                                      entry.isExpanded ? Icons.folder_open : Icons.folder,
                                      color: Colors.amber,
                                    )
                                  else
                                    Icon(
                                      Icons.description,
                                      color: AppTheme.accent.withValues(alpha: 0.7),
                                    ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      node.name,
                                      style: TextStyle(
                                        fontWeight: node.isDirectory ? FontWeight.bold : FontWeight.normal,
                                        color: isDropTarget && canAcceptDrop ? Colors.green[800] : null,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isDropTarget && canAcceptDrop)
                                    const Icon(Icons.add, color: Colors.green, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                      
                      // Make non-directory nodes draggable
                      if (!node.isDirectory) {
                        return TreeDraggable<FileTreeNode>(
                          node: node,
                          feedback: Material(
                            elevation: 4.0,
                            borderRadius: BorderRadius.circular(8.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.description,
                                    color: AppTheme.accent.withValues(alpha: 0.7),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    node.name,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          child: TreeIndentation(
                            entry: entry,
                            guide: customIndentGuide,
                            child: content,
                          ),
                          childWhenDragging: Opacity(
                            opacity: 0.5,
                            child: TreeIndentation(
                              entry: entry,
                              guide: customIndentGuide,
                              child: content,
                            ),
                          ),
                        );
                      }
                      
                      // Return non-draggable content for directories
                      return TreeIndentation(
                        entry: entry,
                        guide: customIndentGuide,
                        child: content,
                      );
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
  
  /// Builds the bottom action buttons
  Widget _buildBottomButtons() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: const BorderSide(color: Colors.grey),
                foregroundColor: Colors.grey,
              ),
              onPressed: _showCreateFileDialog,
              child: const Icon(Icons.add, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: const BorderSide(color: Colors.grey),
                foregroundColor: Colors.grey,
              ),
              onPressed: _refreshFiles,
              child: const Icon(Icons.refresh, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
