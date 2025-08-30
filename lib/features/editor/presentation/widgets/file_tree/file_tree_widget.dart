import 'package:flutter/material.dart';
import 'package:flutter_fancy_tree_view/flutter_fancy_tree_view.dart';
import 'package:path/path.dart' as path;
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/application/services/file_system_service.dart';
import 'package:app/core/utils/dialog_utils.dart';
import 'package:app/core/utils/snackbar_utils.dart';
import 'package:app/core/utils/file_operations_utils.dart';
import 'file_tree_node.dart';
import 'file_tree_builder.dart';

class FileTreeWidget extends StatefulWidget {
  final Project project;
  final FileTreeBuilder treeBuilder;
  final Function(Document, String) onFileSelected;
  final String searchQuery;
  final int? refreshTrigger; // Add this to force refresh

  const FileTreeWidget({
    super.key,
    required this.project,
    required this.treeBuilder,
    required this.onFileSelected,
    this.searchQuery = '',
    this.refreshTrigger,
  });

  @override
  State<FileTreeWidget> createState() => _FileTreeWidgetState();
}

class _FileTreeWidgetState extends State<FileTreeWidget> {
  TreeController<FileTreeNode>? _treeController;
  FileTreeNode? _rootNode;
  String? _selectedFilePath;
  final Set<String> _expandedPaths = {};

  @override
  void initState() {
    super.initState();
    // Initial load - don't preserve expansion, auto-expand root
    _loadTree(preserveExpansion: false);
  }

  @override
  void didUpdateWidget(FileTreeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchQuery != widget.searchQuery ||
        oldWidget.project.id != widget.project.id ||
        oldWidget.refreshTrigger != widget.refreshTrigger) {
      // If project changed, don't preserve expansion (fresh start)
      // If only search changed or refresh triggered, preserve expansion
      final preserveExpansion = oldWidget.project.id == widget.project.id;
      _loadTree(preserveExpansion: preserveExpansion);
    }
  }

  Future<void> _loadTree({bool preserveExpansion = true}) async {
    // Save current expansion states if preserving
    final previousExpansion =
        preserveExpansion ? Set<String>.from(_expandedPaths) : <String>{};

    final root = await widget.treeBuilder.buildProjectTree(
      widget.project.id,
      searchQuery: widget.searchQuery,
    );

    if (mounted) {
      setState(() {
        _rootNode = root;
        // Set expansion states first
        if (preserveExpansion && previousExpansion.isNotEmpty) {
          // Restore previous expansion states
          _expandedPaths.clear();
          _expandedPaths.addAll(previousExpansion);
        } else {
          // First time loading - auto-expand root folder only
          _expandedPaths.clear();
          _expandedPaths.add(root.path);
        }

        _treeController = TreeController<FileTreeNode>(
          roots: [root],
          childrenProvider: (node) => node.children,
          parentProvider: (node) => node.parent,
        );

        // Expand root immediately during creation if it should be expanded
        if (_expandedPaths.contains(root.path) && root.children.isNotEmpty) {
          _treeController!.expand(root);
        }

        // Apply all expansion states after a brief delay for other nodes
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _applyExpansionStates();
        });
      });
    }
  }

  void _applyExpansionStates() {
    if (_treeController == null) return;

    // Recursively apply expansion states
    _applyExpansionToNodes(_treeController!.roots);
  }

  void _applyExpansionToNodes(Iterable<FileTreeNode> nodes) {
    for (final node in nodes) {
      if (node.isDirectory && _expandedPaths.contains(node.path)) {
        _treeController!.expand(node);
        // Recursively apply to children
        if (node.children.isNotEmpty) {
          _applyExpansionToNodes(node.children);
        }
      }
    }
  }

  void _handleNodeTap(FileTreeNode node) {
    if (node.isDirectory) {
      _toggleExpansion(node);
    } else {
      _selectFile(node);
    }
  }

  void _toggleExpansion(FileTreeNode node) {
    if (_treeController == null) return;

    final isCurrentlyExpanded = _expandedPaths.contains(node.path);

    setState(() {
      if (isCurrentlyExpanded) {
        _expandedPaths.remove(node.path);
        _treeController!.collapse(node);
      } else {
        _expandedPaths.add(node.path);
        _treeController!.expand(node);
      }
    });
  }

  Future<void> _selectFile(FileTreeNode node) async {
    debugPrint('Selecting file: ${node.path}');
    setState(() {
      _selectedFilePath = node.path;
    });

    // Find or create document
    final document = await _findOrCreateDocument(node);
    if (document != null) {
      debugPrint('Document created successfully, calling onFileSelected');
      widget.onFileSelected(document, node.name);
    } else {
      debugPrint('Failed to create document for file: ${node.path}');
    }
  }

  Future<Document?> _findOrCreateDocument(FileTreeNode node) async {
    // Look for existing document in project
    for (final doc in widget.project.documents) {
      if (doc.id == node.path) {
        return doc;
      }
    }

    // Create temporary document
    try {
      debugPrint('Attempting to read file: ${node.path}');
      final content = await widget.treeBuilder.repository.readFile(node.path);
      if (content.isFailure) {
        debugPrint('Failed to read file: ${content.error}');
        return null;
      }

      final stat = await widget.treeBuilder.repository.getFileStat(node.path);
      final now = DateTime.now();

      return Document(
        id: node.path,
        title: path.basenameWithoutExtension(node.name),
        createdAt: stat.data?.changed ?? now,
        lastModified: stat.data?.modified ?? now,
        file: GeneralFile(
          content: content.data!,
          fileType: path.extension(node.name).replaceFirst('.', ''),
        ),
        filename: node.name,
      );
    } catch (e) {
      debugPrint('Error creating document: $e');
      return null;
    }
  }

  Future<void> _moveFile(
    FileTreeNode sourceNode,
    FileTreeNode targetNode,
  ) async {
    if (!targetNode.isDirectory) return;

    // Remember if target folder was expanded before the move
    final targetWasExpanded = _expandedPaths.contains(targetNode.path);

    final fileSystemService = FileSystemService();
    MoveFileResponse response;

    if (sourceNode.isDirectory) {
      response = await fileSystemService.moveFolder(
        sourceFolderPath: sourceNode.path,
        targetParentPath: targetNode.path,
      );
    } else {
      response = await fileSystemService.moveFile(
        sourcePath: sourceNode.path,
        targetDirPath: targetNode.path,
      );
    }

    if (mounted) {
      if (response.isSuccess) {
        // Ensure target folder is expanded if it was expanded before
        // If it wasn't expanded before, keep it closed but updated
        if (targetWasExpanded) {
          _expandedPaths.add(targetNode.path);
        }

        SnackBarUtils.showSuccess(context, response.message ?? 'Moved successfully');

        // Refresh the tree while preserving expansion states
        _loadTree(preserveExpansion: true);
      } else {
        SnackBarUtils.showError(context, response.message ?? 'Move failed');
      }
    }
  }

  void _showContextMenu(FileTreeNode node, BuildContext context) {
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

    if (node.isDirectory) {
      menuItems.add(
        PopupMenuItem(
          value: 'newFile',
          child: Row(
            children: [
              Icon(
                Icons.note_add,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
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
            children: [
              Icon(
                Icons.create_new_folder,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              SizedBox(width: 8),
              Text('New Folder'),
            ],
          ),
        ),
      );

      menuItems.add(const PopupMenuDivider());
    }

    menuItems.add(
      PopupMenuItem(
        value: 'rename',
        child: Row(
          children: [
            Icon(
              Icons.edit,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
            SizedBox(width: 8),
            Text('Rename'),
          ],
        ),
      ),
    );

    menuItems.add(
      PopupMenuItem(
        value: 'delete',
        child: Row(
          children: [
            Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.error,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text('Delete ${node.isDirectory ? 'Folder' : 'File'}'),
          ],
        ),
      ),
    );

    showMenu(context: context, position: position, items: menuItems).then((
      value,
    ) {
      if (value != null) {
        _handleContextMenuAction(value, node);
      }
    });
  }

  Future<void> _handleContextMenuAction(
    String action,
    FileTreeNode node,
  ) async {
    switch (action) {
      case 'newFile':
        await _showNewFileDialog(node);
        break;
      case 'newFolder':
        await _showNewFolderDialog(node);
        break;
      case 'rename':
        await _showRenameDialog(node);
        break;
      case 'delete':
        await _confirmAndDeleteItem(node);
        break;
    }
  }

  Future<void> _showNewFileDialog(FileTreeNode parentNode) async {
    final result = await DialogUtils.showCreateFileDialog(
      context: context,
      title: 'New File',
      defaultExtension: 'tex',
    );

    if (result != null && mounted) {
      final fileName = '${result['name']}.${result['type']}';
      await _createNewFile(parentNode, fileName);
    }
  }

  Future<void> _showNewFolderDialog(FileTreeNode parentNode) async {
    final result = await DialogUtils.showInputDialog(
      context: context,
      title: 'New Folder',
      labelText: 'Folder Name',
      hintText: 'images',
      actionButtonText: 'Create',
    );

    if (result != null && result.isNotEmpty && mounted) {
      await _createNewFolder(parentNode, result);
    }
  }

  Future<void> _showRenameDialog(FileTreeNode node) async {
    final result = await DialogUtils.showInputDialog(
      context: context,
      title: 'Rename ${node.isDirectory ? 'Folder' : 'File'}',
      labelText: 'Name',
      initialValue: node.name,
      actionButtonText: 'Rename',
    );

    if (result != null && result.isNotEmpty && result != node.name && mounted) {
      await _renameItem(node, result);
    }
  }

  Future<void> _createNewFile(FileTreeNode parentNode, String fileName) async {
    final result = await FileOperationsUtils.createFileWithConflictResolution(
      context: context,
      parentPath: parentNode.path,
      fileName: fileName,
      content: '',
    );

    if (mounted && result.success) {
      // Ensure parent folder is expanded to show the new file
      _expandedPaths.add(parentNode.path);
      
      // Refresh the tree while preserving expansion states
      _loadTree(preserveExpansion: true);
    }
  }

  Future<void> _createNewFolder(FileTreeNode parentNode, String folderName) async {
    final result = await FileOperationsUtils.createFolderWithConflictResolution(
      context: context,
      parentPath: parentNode.path,
      folderName: folderName,
    );

    if (mounted && result.success) {
      // Ensure parent folder is expanded to show the new folder
      _expandedPaths.add(parentNode.path);
      
      // Refresh the tree while preserving expansion states
      _loadTree(preserveExpansion: true);
    }
  }

  Future<void> _renameItem(FileTreeNode node, String newName) async {
    final result = await FileOperationsUtils.renameWithConflictResolution(
      context: context,
      oldPath: node.path,
      newName: newName,
      isDirectory: node.isDirectory,
    );

    if (mounted && result.success) {
      // If a folder was renamed and was expanded, update the expansion state
      if (node.isDirectory && _expandedPaths.contains(node.path) && result.filePath != null) {
        _expandedPaths.remove(node.path);
        _expandedPaths.add(result.filePath!);
      }

      // Update selection if the renamed item was selected
      if (_selectedFilePath == node.path && result.filePath != null) {
        setState(() {
          _selectedFilePath = result.filePath;
        });
      }

      // Refresh the tree while preserving expansion states
      _loadTree(preserveExpansion: true);
    }
  }

  Future<void> _confirmAndDeleteItem(FileTreeNode node) async {
    final itemType = node.isDirectory ? 'folder' : 'file';
    final content = 'Are you sure you want to delete "${node.name}"?'
        '${node.isDirectory ? '\n\nThis will delete all contents inside the folder.' : ''}';
    
    final result = await DialogUtils.showConfirmationDialog(
      context: context,
      title: 'Delete $itemType',
      content: content,
      confirmButtonText: 'Delete',
      isDangerous: true,
    );

    if (result == true && mounted) {
      await _deleteItem(node);
    }
  }

  Future<void> _deleteItem(FileTreeNode node) async {
    final fileSystemService = FileSystemService();
    bool success;

    if (node.isDirectory) {
      success = await fileSystemService.deleteDirectory(node.path);
    } else {
      success = await fileSystemService.deleteFile(node.path);
    }

    if (mounted) {
      if (success) {
        SnackBarUtils.showSuccess(context, '${node.isDirectory ? 'Folder' : 'File'} "${node.name}" deleted');

        // Clear selection if the deleted item was selected
        if (_selectedFilePath == node.path) {
          setState(() {
            _selectedFilePath = null;
          });
        }

        // Refresh the tree while preserving expansion states
        _loadTree(preserveExpansion: true);
      } else {
        SnackBarUtils.showError(context, 'Failed to delete ${node.isDirectory ? 'folder' : 'file'} "${node.name}"');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_treeController == null || _rootNode == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_rootNode!.children.isEmpty) {
      return const Center(child: Text('No supported files found'));
    }

    return TreeView<FileTreeNode>(
      treeController: _treeController!,
      nodeBuilder: (context, entry) {
        final node = entry.node;
        final isSelected = _selectedFilePath == node.path;

        return TreeDragTarget<FileTreeNode>(
          node: node,
          onNodeAccepted: (details) {
            if (node.isDirectory) {
              _moveFile(details.draggedNode, node);
            }
          },
          builder: (context, details) {
            final isDropTarget = details != null;
            final canAcceptDrop =
                node.isDirectory &&
                details?.draggedNode.path != node.path &&
                path.dirname(details?.draggedNode.path ?? '') != node.path;

            final content = Container(
              decoration: BoxDecoration(
                color:
                    isSelected
                        ? Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.3)
                        : isDropTarget && canAcceptDrop
                        ? Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.3)
                        : (entry.index % 2 == 0
                            ? Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.08)
                            : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.03)),
                border:
                    isSelected
                        ? Border(
                          left: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 3,
                          ),
                        )
                        : isDropTarget && canAcceptDrop
                        ? Border(
                          left: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 3,
                          ),
                        )
                        : null,
              ),
              child: InkWell(
                onTap: () => _handleNodeTap(node),
                onLongPress: () => _showContextMenu(node, context),
                onSecondaryTap: () => _showContextMenu(node, context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4.0,
                    horizontal: 4.0,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        node.isDirectory
                            ? (entry.isExpanded
                                ? Icons.folder_open
                                : Icons.folder)
                            : Icons.description,
                        color:
                            node.isDirectory
                                ? Theme.of(context).colorScheme.secondary
                                : Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          node.name,
                          style: TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isDropTarget && canAcceptDrop)
                        Icon(
                          Icons.add,
                          color: Theme.of(context).colorScheme.primary,
                          size: 16,
                        ),
                    ],
                  ),
                ),
              ),
            );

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
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHigh.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        node.isDirectory
                            ? (entry.isExpanded
                                ? Icons.folder_open
                                : Icons.folder)
                            : Icons.description,
                        color:
                            node.isDirectory
                                ? Theme.of(context).colorScheme.secondary
                                : Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        node.name,
                        style: TextStyle(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.5,
                child: TreeIndentation(
                  entry: entry,
                  guide: IndentGuide.connectingLines(
                    indent: 22.0,
                    origin: 0.5,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  child: content,
                ),
              ),
              child: TreeIndentation(
                entry: entry,
                guide: IndentGuide.connectingLines(
                  indent: 22.0,
                  origin: 0.5,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                child: content,
              ),
            );
          },
        );
      },
    );
  }
}
