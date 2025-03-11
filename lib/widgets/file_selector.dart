import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';
import 'package:flutter_fancy_tree_view/flutter_fancy_tree_view.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../services/file_system_service.dart';
import '../app_state.dart' hide TextSelection;  // Hide TextSelection from app_state.dart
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
  // File system service
  final FileSystemService _fileSystemService = FileSystemService();
  
  // State variables
  Future<FileTreeNode>? _rootFuture;
  TreeController<FileTreeNode>? _treeController;
  String? _selectedDocumentId;
  String? _selectedFileName;
  String _searchQuery = '';
  
  // Track expanded nodes separately
  final Set<String> _expandedPaths = {};
  
  // Colors
  final Color _folderIconColor = Colors.amber;
  final Color _fileIconColor = AppTheme.accent.withValues(alpha: 0.7);
  final Color _dropTargetHighlightColor = Colors.green.withOpacity(0.3);
  final Color _transparentColor = Colors.transparent;
  final Color _dropTargetBorderColor = Colors.green;
  final Color _dropTargetTextColor = Colors.green[800]!;
  final Color _dropTargetIconColor = Colors.green;
  final Color _feedbackTextColor = Colors.black87;

  final Color _buttonBorderColor = Colors.grey;
  final Color _buttonForegroundColor = Colors.grey;
  final Color _buttonIconColor = Colors.grey;

  final Color _errorColor = Colors.red;
  final Color _warningColor = Colors.orange;
  final Color _successColor = Colors.green;
  
  // File selector container colors
  final Color _selectorBackgroundColor = Colors.grey[200]!.withValues(alpha: 0.8);
  final Color _selectorBorderColor = Colors.grey;
  final Color _selectorShadowColor = Colors.black.withValues(alpha: 0.1);
  
  // Selection colors
  final Color _selectedItemBackgroundColor = Colors.blue.withOpacity(0.3);
  final Color _selectedItemBorderColor = Colors.blue;

  final double _editorSideBarWidth = 250;
  final Color _editorSideBarColor = AppTheme.appBarBackground.withValues(alpha: 0.2);
  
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
      MoveFileResponse response;
      
      if (node.isDirectory) {
        // If node is a directory, use moveFolder method
        response = await _fileSystemService.moveFolder(
          sourceFolderPath: sourcePath,
          targetParentPath: targetDir,
          overwrite: false,
        );
      } else {
        // If node is a file, use moveFile method
        response = await _fileSystemService.moveFile(
          sourcePath: sourcePath,
          targetDirPath: targetDir,
          overwrite: false,
        );
      }
      
      _handleMoveFileResponse(response, node.name, sourcePath, targetDir);
    } catch (e) {
      debugPrint('Error moving ${node.isDirectory ? 'folder' : 'file'}: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error moving ${node.isDirectory ? 'folder' : 'file'}: $e'),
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
            backgroundColor: _successColor,
          ),
        );
        break;
        
      case MoveFileResult.fileNotExists:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message!),
            backgroundColor: _errorColor,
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
            backgroundColor: _errorColor,
          ),
        );
        break;
    }
  }
  
  /// Handle case when file already exists at destination
  Future<void> _handleFileExists(String fileName, String sourcePath, String targetDir) async {
    if (!mounted) return;
    
    // Determine if we're working with a file or a folder
    final isDirectory = Directory(sourcePath).existsSync();
    final itemType = isDirectory ? 'folder' : 'file';
    
    // Prompt user for confirmation to overwrite
    final shouldOverwrite = await _confirmOverwriteItem(fileName, itemType);
    if (shouldOverwrite) {
      // Retry with overwrite flag set to true
      final overwriteResponse = isDirectory 
          ? await _fileSystemService.moveFolder(
              sourceFolderPath: sourcePath,
              targetParentPath: targetDir,
              overwrite: true,
            )
          : await _fileSystemService.moveFile(
              sourcePath: sourcePath,
              targetDirPath: targetDir,
              overwrite: true,
            );
      
      if (overwriteResponse.isSuccess) {
        _refreshFiles();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(overwriteResponse.message!),
            backgroundColor: _successColor,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(overwriteResponse.message!),
            backgroundColor: _errorColor,
          ),
        );
      }
    }
  }
  
  /// Confirm whether to overwrite an existing file or folder
  Future<bool> _confirmOverwriteItem(String itemName, String itemType) async {
    if (!mounted) return false;
    
    bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$itemType Already Exists'),
        content: Text('A $itemType named "$itemName" already exists in the destination folder. Do you want to replace it?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: _errorColor,
            ),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    
    return result ?? false;
  }
  
  /// Deletes a file and updates the state
  Future<void> _deleteFile(FileTreeNode node) async {
    final itemPath = node.path;
    final itemName = node.name;
    final isDirectory = node.isDirectory;
    
    // Check if this is the currently selected file
    final isSelectedFile = !isDirectory && 
                          _selectedFileName == itemName && 
                          path.dirname(itemPath) == _selectedDocumentId;
    
    // Delete the file or directory
    bool success;
    if (isDirectory) {
      try {
        await Directory(itemPath).delete(recursive: true);
        success = true;
      } catch (e) {
        debugPrint('Error deleting directory: $e');
        success = false;
      }
    } else {
      success = await _fileSystemService.deleteFile(itemPath);
    }
    
    if (!success || !mounted) return;
    
    // Update app state if the deleted file was selected
    if (isSelectedFile) {
      final appState = Provider.of<AppState>(context, listen: false);
      
      // Clear the current document if it's the one being deleted
      if (appState.currentTexFile == itemName) {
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
          content: Text('${isDirectory ? 'Folder' : 'File'} "${node.name}" deleted'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// Shows a context menu for a file or folder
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

    final List<PopupMenuEntry> menuItems = [];
    
    // Different menu items depending on whether it's a file or directory
    if (node.isDirectory) {
      // Directory-specific options
      menuItems.add(
        PopupMenuItem(
          value: 'newFile',
          child: Row(
            children: const [
              Icon(Icons.note_add, color: Colors.blue, size: 20),
              SizedBox(width: 8),
              Text('New File'),
            ],
          ),
        ),
      );
      
      menuItems.add(
        PopupMenuItem(
          value: 'newFolder',
          child: Row(
            children: const [
              Icon(Icons.create_new_folder, color: Colors.blue, size: 20),
              SizedBox(width: 8),
              Text('New Folder'),
            ],
          ),
        ),
      );
      
      menuItems.add(const PopupMenuDivider());
    }
    
    // Rename option for both files and folders
    menuItems.add(
      PopupMenuItem(
        value: 'rename',
        child: Row(
          children: const [
            Icon(Icons.edit, color: Colors.blue, size: 20),
            SizedBox(width: 8),
            Text('Rename'),
          ],
        ),
      ),
    );
    
    // Delete option for both files and folders
    menuItems.add(
      PopupMenuItem(
        value: 'delete',
        child: Row(
          children: [
            Icon(Icons.delete, color: _errorColor, size: 20),
            SizedBox(width: 8),
            Text('Delete ${node.isDirectory ? 'Folder' : 'File'}'),
          ],
        ),
      ),
    );

    showMenu(
      context: context,
      position: position,
      items: menuItems,
    ).then((value) {
      if (value == 'delete') {
        _confirmDeleteFile(node);
      } else if (value == 'newFile') {
        _showCreateFileDialog(initialDirectory: node.path);
      } else if (value == 'newFolder') {
        _showCreateFolderDialog(parentDirectory: node.path);
      } else if (value == 'rename') {
        _showRenameDialog(node);
      }
    });
  }

  /// Shows a dialog to create a new file with optional initial directory
  void _showCreateFileDialog({String? initialDirectory}) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New LaTeX File'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (initialDirectory != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  'Location: ${initialDirectory.replaceFirst(widget.project.id, '')}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            TextField(
              controller: textController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Enter file name (without .tex)',
                labelText: 'File Name',
              ),
              onSubmitted: (value) => _createNewFile(value, parentDir: initialDirectory),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _createNewFile(textController.text, parentDir: initialDirectory),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
  
  /// Shows a dialog to create a new folder
  void _showCreateFolderDialog({required String parentDirectory}) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Folder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Location: ${parentDirectory.replaceFirst(widget.project.id, '')}',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextField(
              controller: textController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Enter folder name',
                labelText: 'Folder Name',
              ),
              onSubmitted: (value) => _createNewFolder(value, parentDirectory),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _createNewFolder(textController.text, parentDirectory),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
  
  /// Creates a new folder
  Future<void> _createNewFolder(String folderName, String parentDirectory) async {
    if (folderName.isEmpty) return;
    
    try {
      final newFolderPath = path.join(parentDirectory, folderName);
      final directory = Directory(newFolderPath);
      
      // Check if directory already exists
      if (await directory.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Folder "$folderName" already exists'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      
      // Create the directory
      await directory.create();
      
      // Refresh the file tree
      _refreshFiles();
      
      // Show a success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Folder "$folderName" created'),
            backgroundColor: Colors.green,
          ),
        );
      }
      
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Error creating folder: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating folder: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Creates a new file and updates the state to display it
  Future<void> _createNewFile(String fileName, {String? parentDir}) async {
    if (fileName.isEmpty) return;
    
    final directory = parentDir ?? widget.project.id;
    final document = await _fileSystemService.createDocument(directory, fileName);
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

  /// Shows a confirmation dialog for file deletion
  void _confirmDeleteFile(FileTreeNode node) {
    final itemType = node.isDirectory ? 'Folder' : 'File';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $itemType'),
        content: Text('Are you sure you want to delete "${node.name}"?${node.isDirectory ? ' This will delete all contents inside the folder.' : ''}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: _errorColor,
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

  /// Shows a dialog to rename a file or folder
  void _showRenameDialog(FileTreeNode node) {
    final isDirectory = node.isDirectory;
    final itemType = isDirectory ? 'Folder' : 'File';
    
    // Initialize controller with current name (without .tex extension for files)
    final String initialName = isDirectory 
        ? node.name 
        : path.basenameWithoutExtension(node.name);
    
    final textController = TextEditingController(text: initialName);
    
    // Select all text initially to make it easy to replace
    textController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: initialName.length,
    );
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Rename $itemType'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: textController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Enter new name${isDirectory ? '' : ' (without .tex)'}',
                labelText: '$itemType Name',
              ),
              onSubmitted: (value) => _renameItem(node, value),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _renameItem(node, textController.text),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }
  
  /// Rename a file or folder
  Future<void> _renameItem(FileTreeNode node, String newName) async {
    if (newName.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    
    final isDirectory = node.isDirectory;
    final oldPath = node.path;
    final parentDir = path.dirname(oldPath);
    final oldName = path.basename(oldPath);
    
    // For files, add .tex extension if not already present
    final String finalNewName = isDirectory 
        ? newName 
        : newName.endsWith('.tex') ? newName : '$newName.tex';
    
    // Determine the new path
    final String newPath = path.join(parentDir, finalNewName);
    
    // Check if the name is actually changing
    if (finalNewName == oldName) {
      Navigator.of(context).pop();
      return; // Same name, nothing to do
    }
    
    // Check if the target already exists
    final bool targetExists = await FileSystemEntity.isDirectory(newPath) || 
                             await FileSystemEntity.isFile(newPath);
    
    if (targetExists) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('A ${isDirectory ? 'folder' : 'file'} with this name already exists'),
            backgroundColor: Colors.red,
          ),
        );
      }
      Navigator.of(context).pop();
      return;
    }
    
    try {
      bool success = false;
      
      if (isDirectory) {
        // For directories
        try {
          // Manual approach for folder renaming
          final newDir = Directory(newPath);
          
          // Check if source directory exists
          final oldDir = Directory(oldPath);
          if (!await oldDir.exists()) {
            throw Exception('Source directory does not exist');
          }
          
          // Create the new directory
          await newDir.create();
          
          // Copy all contents from old directory to new directory
          await _copyDirectory(oldPath, newPath);
          
          try {
            // Try to delete the old directory and its contents
            await oldDir.delete(recursive: true);
          } catch (e) {
            debugPrint('Warning: Could not delete old directory: $e');
            // Even if we can't delete the old directory, we've still completed the rename
            // So we'll consider this a success and let the user know about any potential duplicates
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Warning: Could not remove the original folder. You may have duplicates.'),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 5),
                ),
              );
            }
          }
          
          success = true;
        } catch (e) {
          debugPrint('Error during folder renaming: $e');
          success = false;
          
          // If we created the new directory but failed during copy or delete,
          // try to clean up by deleting the new directory
          try {
            final newDir = Directory(newPath);
            if (await newDir.exists()) {
              await newDir.delete(recursive: true);
            }
          } catch (cleanupError) {
            debugPrint('Error cleaning up after failed rename: $cleanupError');
          }
        }
      } else {
        // For files
        try {
          final isSelectedFile = _selectedFileName == node.name && 
                                path.dirname(oldPath) == _selectedDocumentId;
          
          // Check if source file exists
          final oldFile = File(oldPath);
          if (!await oldFile.exists()) {
            throw Exception('Source file does not exist');
          }
          
          // Try the faster copy-and-delete approach first
          try {
            await oldFile.copy(newPath);
            await oldFile.delete();
          } catch (e) {
            debugPrint('File copy failed, falling back to read/write: $e');
            // Fall back to read/write approach
            final content = await _fileSystemService.readFile(oldPath);
            final newFile = File(newPath);
            await newFile.writeAsString(content);
            await oldFile.delete();
          }
          
          success = true;
          
          // Update selection if necessary
          if (isSelectedFile && mounted) {
            setState(() {
              _selectedFileName = finalNewName;
            });
            
            // Update app state
            final appState = Provider.of<AppState>(context, listen: false);
            if (appState.currentTexFile == node.name) {
              // Try to get the new file content
              String newContent;
              try {
                newContent = await _fileSystemService.readFile(newPath);
              } catch (e) {
                // If we can't read the new file, use an empty string as a fallback
                debugPrint('Error reading new file: $e');
                newContent = '';
              }
              
              // Create a temporary document with the new file
              final stat = await File(newPath).stat();
              final document = Document(
                id: newPath,
                title: path.basenameWithoutExtension(finalNewName),
                description: 'LaTeX Document',
                createdAt: stat.changed,
                lastModified: stat.modified,
                author: 'User',
                color: AppTheme.accent,
                files: [
                  TexFile(
                    name: finalNewName,
                    content: newContent,
                    lastModified: stat.modified,
                  ),
                ],
                mainFile: finalNewName,
                category: 'Document',
              );
              
              // Update the editor
              await appState.setCurrentDocument(path.dirname(newPath), texFile: finalNewName);
              
              // Notify parent through callback
              widget.onFileSelected(document, finalNewName);
            }
          }
        } catch (e) {
          debugPrint('Error renaming file: $e');
          success = false;
          
          // If we created the new file but failed during the process,
          // try to clean up by deleting the new file
          try {
            final newFile = File(newPath);
            if (await newFile.exists()) {
              await newFile.delete();
            }
          } catch (cleanupError) {
            debugPrint('Error cleaning up after failed rename: $cleanupError');
          }
        }
      }
      
      // Show success message and refresh file tree
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${isDirectory ? 'Folder' : 'File'} renamed to "$finalNewName"'),
            backgroundColor: Colors.green,
          ),
        );
        _refreshFiles();
      }
    } catch (e) {
      debugPrint('Error in rename operation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error renaming ${isDirectory ? 'folder' : 'file'}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
    
    Navigator.of(context).pop();
  }

  /// Helper method to recursively copy directory contents
  Future<void> _copyDirectory(String sourcePath, String targetPath) async {
    final sourceDir = Directory(sourcePath);
    final targetDir = Directory(targetPath);
    
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    
    try {
      await for (var entity in sourceDir.list()) {
        final String entityBasename = path.basename(entity.path);
        final String newEntityPath = path.join(targetPath, entityBasename);
        
        if (entity is File) {
          try {
            // Try the faster copy method first
            await entity.copy(newEntityPath);
          } catch (e) {
            // Fall back to read/write if copy fails
            final content = await entity.readAsString();
            await File(newEntityPath).writeAsString(content);
          }
        } else if (entity is Directory) {
          await _copyDirectory(entity.path, newEntityPath);
        }
      }
    } catch (e) {
      debugPrint('Error copying directory contents: $e');
      rethrow;
    }
  }

  //----------------------------------------------------------------------------
  // Widget Building
  //----------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _editorSideBarWidth,
      decoration: BoxDecoration(
        color: _editorSideBarColor,
        border: Border(
          right: BorderSide(color: AppTheme.appBarLine.withValues(alpha: 0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSearchBox(),
          _buildCustomButtons(),
          _buildFileList(),
        ],
      ),
    );
  }
  
  /// Builds the search box at the top
  Widget _buildSearchBox() {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 8, bottom: 2),
      height: 40,
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search',
          prefixIcon: const Icon(Icons.search),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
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

  /// Builds the bottom action buttons
  Widget _buildCustomButtons() {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 8, bottom: 2),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: BorderSide(color: _buttonBorderColor),
                foregroundColor: _buttonForegroundColor,
              ),
              onPressed: () => _showCreateFileDialog(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note_add, color: _buttonIconColor, size: 18),
                  const SizedBox(width: 4),
                  const Text('File', style: TextStyle(fontSize: 12))
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: BorderSide(color: _buttonBorderColor),
                foregroundColor: _buttonForegroundColor,
              ),
              onPressed: () => _showCreateFolderDialog(parentDirectory: widget.project.id),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.create_new_folder, color: _buttonIconColor, size: 18),
                  const SizedBox(width: 4),
                  const Text('Folder', style: TextStyle(fontSize: 12))
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: BorderSide(color: _buttonBorderColor),
                foregroundColor: _buttonForegroundColor,
              ),
              onPressed: _refreshFiles,
              child: Icon(Icons.refresh, color: _buttonIconColor, size: 18),
            ),
          ),
        ],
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

          final itemBorderRadius = BorderRadius.circular(6.0);
          return Container(
            decoration: BoxDecoration(
              color: _selectorBackgroundColor,
              borderRadius: itemBorderRadius,
              border: Border.all(
                color: _selectorBorderColor,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _selectorShadowColor,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            margin: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 8.0),
            child: ClipRRect(
              borderRadius: itemBorderRadius,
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
                        
                        // Additional validation for directories
                        if (details.draggedNode.isDirectory) {
                          // Prevent dropping a directory into itself or its subdirectories
                          if (node.path.startsWith(details.draggedNode.path)) {
                            // Show an error message
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Cannot move a folder into itself or its subfolder'),
                                backgroundColor: _errorColor,
                              ),
                            );
                            return;
                          }
                        }
                        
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
                      bool canAcceptDrop = node.isDirectory && 
                                          details?.draggedNode.path != node.path &&
                                          path.dirname(details?.draggedNode.path ?? '') != node.path;
                                          
                      // Additional validation for directories
                      if (canAcceptDrop && 
                          details != null && 
                          details.draggedNode.isDirectory && 
                          node.path.startsWith(details.draggedNode.path)) {
                        canAcceptDrop = false;
                      }
                      
                      // Auto-expand folders when hovering during drag
                      if (canAcceptDrop && 
                          node.isDirectory && 
                          !_expandedPaths.contains(node.path) && 
                          details != null) {
                        // Use a delayed future to expand after a short hover
                        Future.delayed(Duration(milliseconds: 600), () {
                          if (mounted && 
                              canAcceptDrop && 
                              node.isDirectory && 
                              !_expandedPaths.contains(node.path) && 
                              _treeController != null) {
                            setState(() {
                              _expandedPaths.add(node.path);
                              _treeController!.setExpansionState(node, true);
                            });
                          }
                        });
                      }
                      
                      final highlightColor = isDropTarget && canAcceptDrop
                          ? _dropTargetHighlightColor
                          : _transparentColor;
                                            
                      Widget content = Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected 
                                ? _selectedItemBackgroundColor
                                : isDropTarget && canAcceptDrop
                                    ? highlightColor
                                    : null,
                            // Use border left instead of full border for selection
                            border: isSelected 
                                ? Border(
                                    left: BorderSide(
                                      color: _selectedItemBorderColor,
                                      width: 3.0,
                                    ),
                                  )
                                : isDropTarget && canAcceptDrop
                                    ? Border(
                                        left: BorderSide(
                                          color: _dropTargetBorderColor,
                                          width: 3.0,
                                        ),
                                      )
                                    : null,
                          ),
                          child: InkWell(
                            onTap: () => _handleFileSelection(node),
                            onLongPress: () => _showFileContextMenu(node, context),
                            onSecondaryTap: () => _showFileContextMenu(node, context),
                            // Remove borderRadius to make it a full line
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 4.0),
                              child: Row(
                                mainAxisSize: MainAxisSize.max, // Ensure row takes full width
                                children: [
                                  if (node.isDirectory)
                                    Icon(
                                      entry.isExpanded ? Icons.folder_open : Icons.folder,
                                      color: _folderIconColor,
                                    )
                                  else
                                    Icon(
                                      Icons.description,
                                      color: _fileIconColor,
                                    ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      node.name,
                                      style: TextStyle(
                                        fontWeight: node.isDirectory ? FontWeight.bold : FontWeight.normal,
                                        color: isDropTarget && canAcceptDrop ? _dropTargetTextColor : null,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isDropTarget && canAcceptDrop)
                                    Icon(Icons.add, color: _dropTargetIconColor, size: 16),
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
                                    color: _fileIconColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    node.name,
                                    style: TextStyle(
                                      color: _feedbackTextColor,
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
                      
                      // Make directory nodes draggable too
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
                                  entry.isExpanded ? Icons.folder_open : Icons.folder,
                                  color: _folderIconColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  node.name,
                                  style: TextStyle(
                                    color: _feedbackTextColor,
                                    fontWeight: FontWeight.bold,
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
}
