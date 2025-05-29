import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';
import '../services/file_system_service.dart';
import 'package:flutter_fancy_tree_view/flutter_fancy_tree_view.dart';
import '../models/project.dart';
import '../models/document.dart';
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

  // Controller for the search field
  late final TextEditingController _searchController;

  // Colors - using static constants for optimization
  static const Color _transparentColor = Colors.transparent;
  final Color _folderIconColor = Colors.amber;
  final Color _fileIconColor = Colors.blue.shade500;
  final Color _dropTargetHighlightColor = Colors.green.withOpacity(0.3);
  final Color _dropTargetBorderColor = Colors.green;
  final Color _dropTargetTextColor = Colors.green[800]!;
  final Color _dropTargetIconColor = Colors.green;
  final Color _feedbackTextColor = Colors.black87;
  final Color _errorColor = Colors.red;
  final Color _warningColor = Colors.orange;
  final Color _successColor = Colors.green;
  final Color _selectedItemBackgroundColor = AppTheme.accent.withOpacity(0.3);
  final Color _selectedItemBorderColor = AppTheme.accent;
  // Alternating row background colors
  final Color _rowColorEven = Colors.white.withOpacity(0.08);
  final Color _rowColorOdd = Colors.white.withOpacity(0.03);

  // We use entry.index for alternating row colors instead of a counter

  /// Initialize the tree controller with the given root
  void _initTreeController(FileTreeNode root) {
    _treeController = TreeController<FileTreeNode>(
      roots: [root],
      childrenProvider: (node) => node.children,
      parentProvider: (node) => node.parent,
    );

    // Auto-expand the root node
    if (!_expandedPaths.contains(root.path)) {
      _expandedPaths.add(root.path);
      _treeController!.setExpansionState(root, true);
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize the search controller
    _searchController = TextEditingController();
    _refreshFiles();
  }

  @override
  void dispose() {
    // Clean up controllers to prevent memory leaks
    _treeController?.dispose();
    _searchController.dispose();
    super.dispose();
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

  /// Loads all files from the project directory and builds the tree
  Future<FileTreeNode> _loadProjectFiles({
    Set<String>? previousExpandedPaths,
  }) async {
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
      if (await _fileSystemService.exists(widget.project.id)) {
        // Get all files and directories
        final allEntities =
            await projectDir
                .list(recursive: true)
                .where(
                  (entity) =>
                      entity is File &&
                          FileSystemService.supportedFileExtensions.contains(
                            path.extension(entity.path).toLowerCase(),
                          ) ||
                      entity is Directory,
                )
                .toList();

        // Create a lookup map to quickly find parent nodes
        final Map<String, FileTreeNode> nodeMap = {widget.project.id: root};

        // Sort entities - directories first, then alphabetically by name
        allEntities.sort((a, b) {
          final aIsDir = a is Directory;
          final bIsDir = b is Directory;

          // If one is a directory and the other is a file, the directory comes first
          if (aIsDir && !bIsDir) return -1;
          if (!aIsDir && bIsDir) return 1;

          // Otherwise, sort alphabetically by basename
          return path
              .basename(a.path)
              .toLowerCase()
              .compareTo(path.basename(b.path).toLowerCase());
        });

        // First pass: Create all directory nodes to ensure proper hierarchy
        for (var entity in allEntities) {
          if (entity is Directory) {
            final entityPath = entity.path;

            // Skip if this directory is already in the map
            if (nodeMap.containsKey(entityPath)) continue;

            // Ensure all parent directories exist in the map
            String parentPath = path.dirname(entityPath);
            _ensureParentPathExists(parentPath, nodeMap, root);

            // Create node for the directory
            final directoryName = path.basename(entityPath);
            final node = FileTreeNode(
              name: directoryName,
              path: entityPath,
              isDirectory: true,
            );

            // Add the directory node to its parent
            final parentNode = nodeMap[parentPath]!;
            parentNode.addChild(node);
            nodeMap[entityPath] = node;
          }
        }

        // Second pass: Add all files to their parent directories
        for (var entity in allEntities) {
          if (entity is File) {
            final entityPath = entity.path;
            final entityName = path.basename(entityPath);
            final parentPath = path.dirname(entityPath);

            // Skip files that don't match the search query (if any)
            if (_searchQuery.isNotEmpty &&
                !entityName.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                )) {
              continue;
            }

            // Ensure parent path exists in the map
            _ensureParentPathExists(parentPath, nodeMap, root);

            // Create node for the file
            final node = FileTreeNode(
              name: entityName,
              path: entityPath,
              isDirectory: false,
            );

            // Add the file node to its parent
            final parentNode = nodeMap[parentPath]!;
            parentNode.addChild(node);
            nodeMap[entityPath] = node;
          }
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
          _expandedPaths.add(
            root.path,
          ); // Always add root path to expanded paths

          // Apply expansion state to the new tree controller
          _applyExpandedPaths();
        }
      });
    }

    return root;
  }

  /// Ensures that a parent path exists in the node map
  /// Creates any missing directories along the path
  void _ensureParentPathExists(
    String parentPath,
    Map<String, FileTreeNode> nodeMap,
    FileTreeNode root,
  ) {
    if (nodeMap.containsKey(parentPath)) {
      // Path already exists in the tree
      return;
    }

    // Create parent directories if they don't exist in the tree
    String currentPath = widget.project.id;
    final relativePath = path.relative(parentPath, from: widget.project.id);

    if (relativePath == '.') {
      // This is the root directory, which should already be in the map
      return;
    }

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

  /// Apply the expanded paths to the tree controller
  void _applyExpandedPaths() {
    if (_treeController == null) return;

    // Start from root nodes and recursively expand nodes based on tracked paths
    _expandNodes(_treeController!.roots.toList());
  }

  /// Optimized search function to search through the file tree
  void _performSearch(String query) {
    // Save current expanded paths before refreshing for search
    final expandedPathsCopy = Set<String>.from(_expandedPaths);

    setState(() {
      _searchQuery = query.toLowerCase();
      _rootFuture = _loadProjectFiles(previousExpandedPaths: expandedPathsCopy);
    });

    // Update the controller text if it doesn't match the query
    // (this can happen when the clear button is used)
    if (_searchController.text != query) {
      _searchController.text = query;
    }
  }

  // Helper function to recursively find and expand nodes
  void _expandNodes(List<FileTreeNode> nodes) {
    for (final node in nodes) {
      if (node.isDirectory && _expandedPaths.contains(node.path)) {
        _treeController!.setExpansionState(node, true);
      }
      if (node.isDirectory && node.children.isNotEmpty) {
        _expandNodes(node.children.toList());
      }
    }
  }

  /// Move a file from one directory to another
  Future<void> _moveFile(FileTreeNode node, FileTreeNode targetNode) async {
    if (!targetNode.isDirectory) return;

    final sourcePath = node.path;
    final targetDir = targetNode.path;

    // Check if paths are the same by comparing normalized absolute paths
    final sourceDir = path.dirname(sourcePath);
    final normalizedSourceDir = path.normalize(sourceDir);
    final normalizedTargetDir = path.normalize(targetDir);

    // Check if source and target paths are the same
    if (normalizedSourceDir == normalizedTargetDir) {
      debugPrint('File is already in the target directory, no need to move');
      return;
    }

    // Check if we're trying to move a directory into itself or a subdirectory of itself
    if (node.isDirectory &&
        normalizedTargetDir.startsWith('${node.path}${path.separator}')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot move a folder into itself or its subfolder'),
            backgroundColor: _errorColor,
          ),
        );
      }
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
            content: Text(
              'Error moving ${node.isDirectory ? 'folder' : 'file'}: $e',
            ),
            backgroundColor: _errorColor,
          ),
        );
      }
    }
  }

  /// Handle response from move file operation
  void _handleMoveFileResponse(
    MoveFileResponse response,
    String fileName,
    String sourcePath,
    String targetDir,
  ) {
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
  Future<void> _handleFileExists(
    String fileName,
    String sourcePath,
    String targetDir,
  ) async {
    if (!mounted) return;

    // Determine if we're working with a file or a folder
    final isDirectory =
        await _fileSystemService.exists(sourcePath) &&
        Directory(sourcePath).existsSync();
    final itemType = isDirectory ? 'folder' : 'file';

    // Prompt user for confirmation to overwrite
    final shouldOverwrite = await _confirmOverwriteItem(fileName, itemType);
    if (shouldOverwrite) {
      // Retry with overwrite flag set to true
      final overwriteResponse =
          isDirectory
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
      builder:
          (context) => AlertDialog(
            title: Text('$itemType Already Exists'),
            content: Text(
              'A $itemType named "$itemName" already exists in the destination folder. Do you want to replace it?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: _errorColor),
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
    final isSelectedFile =
        !isDirectory &&
        _selectedFileName == itemName &&
        path.dirname(itemPath) == _selectedDocumentId;

    // Delete the file or directory
    bool success;
    if (isDirectory) {
      success = await _fileSystemService.deleteDirectory(itemPath);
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
          timestamp: DateTime.now().millisecondsSinceEpoch,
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
          content: Text(
            '${isDirectory ? 'Folder' : 'File'} "${node.name}" deleted',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// Shows a context menu for a file or folder
  void _showFileContextMenu(FileTreeNode node, BuildContext context) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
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

    showMenu(context: context, position: position, items: menuItems).then((
      value,
    ) {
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
    final fileTypeController = TextEditingController(text: 'tex');
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('New File'),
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
                    hintText: 'Enter file name (without extension)',
                    labelText: 'File Name',
                  ),
                  onSubmitted:
                      (value) => _createNewFile(
                        value,
                        parentDir: initialDirectory,
                        fileType: fileTypeController.text,
                      ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: fileTypeController,
                  decoration: const InputDecoration(
                    hintText: 'Enter file extension (without dot)',
                    labelText: 'File Type',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed:
                    () => _createNewFile(
                      textController.text,
                      parentDir: initialDirectory,
                      fileType: fileTypeController.text,
                    ),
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
      builder:
          (context) => AlertDialog(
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
                  onSubmitted:
                      (value) => _createNewFolder(value, parentDirectory),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed:
                    () =>
                        _createNewFolder(textController.text, parentDirectory),
                child: const Text('Create'),
              ),
            ],
          ),
    );
  }

  /// Creates a new folder
  Future<void> _createNewFolder(
    String folderName,
    String parentDirectory,
  ) async {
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
  Future<void> _createNewFile(
    String fileName, {
    String? parentDir,
    String fileType = 'tex',
  }) async {
    if (fileName.isEmpty) return;

    // Check if the file extension is supported
    final fileExtension = '.$fileType';
    if (!FileSystemService.supportedFileExtensions.contains(
      fileExtension.toLowerCase(),
    )) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unsupported file type: $fileType. Please use one of the supported extensions: ${FileSystemService.supportedFileExtensions.map((e) => e.substring(1)).join(', ')}',
          ),
          backgroundColor: _errorColor,
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }

    final directory = parentDir ?? widget.project.id;

    // Create a file path with the specified extension
    final fullFileName = '${fileName}.${fileType}';
    final filePath = path.join(directory, fullFileName);

    // Create the file with appropriate content based on file type
    String initialContent = '';
    if (fileType == 'tex') {
      initialContent = "${fileName} This is a new LaTeX file.";
    } else if (fileType == 'txt') {
      initialContent = 'This is a new text file.';
    } else if (fileType == 'md') {
      initialContent = '# ${fileName} This is a new markdown file.';
    }

    // Write the file
    final success = await _fileSystemService.writeFile(
      filePath,
      initialContent,
    );
    if (!success || !mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create file: $fullFileName'),
          backgroundColor: _errorColor,
        ),
      );
      return;
    }

    // Create a document object
    final now = DateTime.now();
    final document = Document(
      id: filePath,
      title: fileName,
      createdAt: now,
      lastModified: now,
      file: GeneralFile(content: initialContent, fileType: fileType),
      filename: fullFileName,
    );

    // Save current expanded paths before refreshing
    final expandedPathsCopy = Set<String>.from(_expandedPaths);

    // Update local state
    setState(() {
      _rootFuture = _loadProjectFiles(previousExpandedPaths: expandedPathsCopy);
      _selectedDocumentId = directory;
      _selectedFileName = fullFileName;
    });

    // Update app state
    await _updateAppStateWithNewFile(document, fullFileName);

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
      builder:
          (context) => AlertDialog(
            title: Text('Delete $itemType'),
            content: Text(
              'Are you sure you want to delete "${node.name}"?${node.isDirectory ? ' This will delete all contents inside the folder.' : ''}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: _errorColor),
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
  Future<void> _updateAppStateWithNewFile(
    Document document,
    String fileName,
  ) async {
    final appState = Provider.of<AppState>(context, listen: false);

    // Reload the project to include the new file
    final updatedProject = await _fileSystemService.getProjectById(
      widget.project.id,
    );
    if (updatedProject != null) {
      await appState.setCurrentProject(updatedProject);
    }

    // Set the current document - pass the full file path directly
    await appState.setCurrentDocumentById(document.id);

    // Notify parent through callback
    widget.onFileSelected(document, fileName);
  }

  /// Finds an existing document or creates a temporary one
  Future<Document?> _findOrCreateDocument(
    String filePath,
    String fileName,
  ) async {
    // Look for the document in the project's document list
    for (var doc in widget.project.documents) {
      if (doc.id == filePath ||
          (doc.id == path.dirname(filePath) && doc.filename == fileName)) {
        return doc;
      }
    }

    // Create a temporary document
    try {
      final content = await _fileSystemService.readFile(filePath);
      final stat = await File(filePath).stat();

      return Document(
        id: filePath,
        title: path.basenameWithoutExtension(fileName),
        createdAt: stat.changed,
        lastModified: stat.modified,
        file: GeneralFile(
          content: content,
          fileType: path.extension(fileName).replaceFirst('.', ''),
        ),
        filename: fileName,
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

    // For files, get the base name and extension
    String initialName;
    String initialExtension = '';

    if (isDirectory) {
      initialName = node.name;
    } else {
      initialName = path.basenameWithoutExtension(node.name);
      initialExtension = path.extension(node.name).replaceFirst('.', '');
    }

    final textController = TextEditingController(text: initialName);
    final fileTypeController = TextEditingController(text: initialExtension);

    // Select all text initially to make it easy to replace
    textController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: initialName.length,
    );

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text('Rename $itemType'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: textController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText:
                        'Enter new name${isDirectory ? '' : ' (without extension)'}',
                    labelText: '$itemType Name',
                  ),
                  onSubmitted:
                      isDirectory ? (value) => _renameItem(node, value) : null,
                ),
                if (!isDirectory) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: fileTypeController,
                    decoration: const InputDecoration(
                      hintText: 'Enter file extension (without dot)',
                      labelText: 'File Type',
                    ),
                    onSubmitted:
                        (value) => _renameItem(
                          node,
                          textController.text,
                          fileType: value,
                        ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed:
                    () => _renameItem(
                      node,
                      textController.text,
                      fileType: isDirectory ? null : fileTypeController.text,
                    ),
                child: const Text('Rename'),
              ),
            ],
          ),
    );
  }

  /// Rename a file or folder
  Future<void> _renameItem(
    FileTreeNode node,
    String newName, {
    String? fileType,
  }) async {
    if (newName.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    final isDirectory = node.isDirectory;
    final oldPath = node.path;
    final oldName = path.basename(oldPath);

    // For files, add the extension
    String finalNewName;
    if (isDirectory) {
      finalNewName = newName;
    } else {
      // If fileType is provided, use it; otherwise extract from the old name
      final extension =
          fileType ?? path.extension(oldName).replaceFirst('.', '');
      finalNewName = newName.contains('.') ? newName : '$newName.$extension';
    }

    // Check if the name is actually changing
    if (finalNewName == oldName) {
      Navigator.of(context).pop();
      return; // Same name, nothing to do
    }

    try {
      RenameResponse response;

      if (isDirectory) {
        // For directories
        response = await _fileSystemService.renameFolder(
          oldPath: oldPath,
          newName: finalNewName,
          overwrite: false,
        );
      } else {
        // For files
        response = await _fileSystemService.renameFile(
          oldPath: oldPath,
          newName: finalNewName,
          overwrite: false,
        );

        // Update selection and app state if this was the selected file
        if (response.success && response.newPath != null) {
          final isSelectedFile =
              _selectedFileName == node.name &&
              path.dirname(oldPath) == _selectedDocumentId;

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
                newContent = await _fileSystemService.readFile(
                  response.newPath!,
                );
              } catch (e) {
                // If we can't read the new file, use an empty string as a fallback
                debugPrint('Error reading new file: $e');
                newContent = '';
              }

              // Create a temporary document with the new file
              final stat = await File(response.newPath!).stat();
              final document = Document(
                id: response.newPath!,
                title: path.basenameWithoutExtension(finalNewName),
                createdAt: stat.changed,
                lastModified: stat.modified,
                file: GeneralFile(
                  content: newContent,
                  fileType: path.extension(finalNewName).replaceFirst('.', ''),
                ),
                filename: finalNewName,
              );

              // Update the editor
              await appState.setCurrentDocumentById(
                path.dirname(response.newPath!),
                texFile: finalNewName,
              );

              // Notify parent through callback
              widget.onFileSelected(document, finalNewName);
            }
          }
        }
      }

      // Handle the response
      if (response.success) {
        // Show success message and refresh file tree
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message),
            backgroundColor: response.warning ? _warningColor : _successColor,
          ),
        );
        _refreshFiles();
      } else if (response.errorType == RenameErrorType.targetExists) {
        // Handle case when target already exists - could add confirmation dialog here
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message),
            backgroundColor: _errorColor,
          ),
        );
      } else {
        // Handle other errors
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response.message),
            backgroundColor: _errorColor,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error in rename operation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error renaming ${isDirectory ? 'folder' : 'file'}: $e',
            ),
            backgroundColor: _errorColor,
          ),
        );
      }
    }

    Navigator.of(context).pop();
  }

  //----------------------------------------------------------------------------
  // Widget Building
  //----------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Container(
      // Width is now controlled by the parent widget
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.0),
        borderRadius: BorderRadius.circular(0),
        border: Border(
          right: BorderSide(color: AppTheme.appBarLine, width: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_buildSearchBox(), _buildCustomButtons(), _buildFileList()],
      ),
    );
  }

  /// Builds the search box at the top
  Widget _buildSearchBox() {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 8, bottom: 2),
      height: 40,
      child: TextField(
        style: TextStyle(color: AppTheme.text, fontSize: 12),
        controller: _searchController,
        onChanged: (value) => _performSearch(value),
        decoration: InputDecoration(
          hintText: 'Search',
          hintStyle: TextStyle(color: AppTheme.textSecondary),
          prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          fillColor: Colors.white.withOpacity(0.1),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: AppTheme.accent),
          ),
          // Add clear button when there's text
          suffixIcon:
              _searchQuery.isNotEmpty
                  ? IconButton(
                    icon: const Icon(
                      Icons.clear,
                      color: AppTheme.textSecondary,
                    ),
                    onPressed: () => _performSearch(''),
                  )
                  : null,
        ),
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
                side: BorderSide(color: Colors.white.withOpacity(0.3)),
                foregroundColor: AppTheme.text,
                backgroundColor: Colors.white.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => _showCreateFileDialog(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note_add, color: AppTheme.text, size: 18),
                  // const SizedBox(width: 4),
                  // const Text('File', style: TextStyle(fontSize: 12))
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: BorderSide(color: Colors.white.withOpacity(0.3)),
                foregroundColor: AppTheme.text,
                backgroundColor: Colors.white.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed:
                  () => _showCreateFolderDialog(
                    parentDirectory: widget.project.id,
                  ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.create_new_folder, color: AppTheme.text, size: 18),
                  // const SizedBox(width: 4),
                  // const Text('Folder', style: TextStyle(fontSize: 12))
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            // width: 40,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                side: BorderSide(color: Colors.white.withOpacity(0.3)),
                foregroundColor: AppTheme.text,
                backgroundColor: Colors.white.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: _refreshFiles,
              child: Icon(Icons.refresh, color: AppTheme.text, size: 18),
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
        _initTreeController(root);
      }
    }

    // Create a custom indent guide configuration
    final customIndentGuide = IndentGuide.connectingLines(
      // Set the indent per level (default is 40.0)
      indent: 22.0,
      // Set the line origin (0.0 = start, 0.5 = center, 1.0 = end)
      origin: 0.5,
      color: Theme.of(context).colorScheme.outlineVariant,
      thickness: 1,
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
            _initTreeController(root);
          }

          final itemBorderRadius = BorderRadius.circular(6.0);
          return Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: itemBorderRadius,
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            margin: const EdgeInsets.fromLTRB(8.0, 8.0, 8.0, 8.0),
            child: ClipRRect(
              borderRadius: itemBorderRadius,
              child: TreeView<FileTreeNode>(
                treeController: _treeController!,
                // Add a key to force rebuild when the tree changes
                key: ValueKey(_treeController!.roots.toString()),
                nodeBuilder: (context, entry) {
                  // We no longer need to track row counter here as we're using entry.index directly

                  final node = entry.node;
                  final isSelected =
                      !node.isDirectory &&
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
                                content: Text(
                                  'Cannot move a folder into itself or its subfolder',
                                ),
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
                                if (wasExpanded &&
                                    !_expandedPaths.contains(node.path)) {
                                  setState(() {
                                    _expandedPaths.add(node.path);
                                    _treeController!.setExpansionState(
                                      node,
                                      true,
                                    );
                                  });
                                } else if (!wasExpanded &&
                                    _expandedPaths.contains(node.path)) {
                                  setState(() {
                                    _expandedPaths.remove(node.path);
                                    _treeController!.setExpansionState(
                                      node,
                                      false,
                                    );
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
                      bool canAcceptDrop =
                          node.isDirectory &&
                          details?.draggedNode.path != node.path &&
                          path.dirname(details?.draggedNode.path ?? '') !=
                              node.path;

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

                      final highlightColor =
                          isDropTarget && canAcceptDrop
                              ? _dropTargetHighlightColor
                              : _transparentColor;

                      // Determine background color based on tree level and node index for consistent alternating rows
                      // Using entry.level ensures consistent alternating colors even during drag operations
                      final int nodeIndex = entry.index;
                      final Color rowBackgroundColor =
                          nodeIndex % 2 == 0 ? _rowColorEven : _rowColorOdd;

                      Widget content = Material(
                        color: Colors.transparent,
                        child: Container(
                          decoration: BoxDecoration(
                            color:
                                isSelected
                                    ? _selectedItemBackgroundColor
                                    : isDropTarget && canAcceptDrop
                                    ? highlightColor
                                    : rowBackgroundColor,
                            // Use border left instead of full border for selection
                            border:
                                isSelected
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
                            onLongPress:
                                () => _showFileContextMenu(node, context),
                            onSecondaryTap:
                                () => _showFileContextMenu(node, context),
                            // Remove borderRadius to make it a full line
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4.0,
                                horizontal: 4.0,
                              ),
                              child: Row(
                                mainAxisSize:
                                    MainAxisSize
                                        .max, // Ensure row takes full width
                                children: [
                                  if (node.isDirectory)
                                    Icon(
                                      entry.isExpanded
                                          ? Icons.folder_open
                                          : Icons.folder,
                                      color: _folderIconColor,
                                    )
                                  else
                                    Icon(
                                      Icons.description,
                                      color: _fileIconColor,
                                    ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      node.name,
                                      style: TextStyle(
                                        // fontWeight: node.isDirectory ? FontWeight.bold : FontWeight.normal,
                                        fontWeight: FontWeight.normal,
                                        color:
                                            isDropTarget && canAcceptDrop
                                                ? _dropTargetTextColor
                                                : null,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isDropTarget && canAcceptDrop)
                                    Icon(
                                      Icons.add,
                                      color: _dropTargetIconColor,
                                      size: 16,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );

                      // Make the node draggable (both files and folders)
                      return TreeDraggable<FileTreeNode>(
                        node: node,
                        feedback: Material(
                          elevation: 4.0,
                          borderRadius: BorderRadius.circular(8.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  // Show appropriate icon based on node type
                                  node.isDirectory
                                      ? (entry.isExpanded
                                          ? Icons.folder_open
                                          : Icons.folder)
                                      : Icons.description,
                                  color:
                                      node.isDirectory
                                          ? _folderIconColor
                                          : _fileIconColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  node.name,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight:
                                        node.isDirectory
                                            ? FontWeight.bold
                                            : FontWeight.normal,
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
