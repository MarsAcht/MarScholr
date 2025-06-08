import 'package:flutter/material.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../repositories/file_system_repository.dart';
import '../services/file_operations_service.dart';
import '../utils/dialog_utils.dart';
import '../utils/file_operations_utils.dart';
import 'file_tree/file_tree_widget.dart';
import 'file_tree/file_tree_builder.dart';

class FileSelector extends StatefulWidget {
  final Project project;
  final Function(Document, String) onFileSelected;

  const FileSelector({
    super.key,
    required this.project,
    required this.onFileSelected,
  });

  @override
  State<FileSelector> createState() => _FileSelectorState();
}

class _FileSelectorState extends State<FileSelector> {
  late final FileSystemRepository _repository;
  late final FileOperationsService _fileService;
  late final FileTreeBuilder _treeBuilder;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _refreshTrigger = 0;

  @override
  void initState() {
    super.initState();
    _repository = LocalFileSystemRepository();
    _fileService = FileOperationsService(_repository);
    _treeBuilder = FileTreeBuilder(_repository);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  Future<void> _showCreateFileDialog() async {
    final result = await DialogUtils.showCreateFileDialog(
      context: context,
      title: 'Create New File',
      defaultExtension: 'tex',
    );

    if (result != null && mounted) {
      final fileName = '${result['name']}.${result['type']}';
      final operationResult = await FileOperationsUtils.createFileWithConflictResolution(
        context: context,
        parentPath: widget.project.id,
        fileName: fileName,
        content: '',
      );

      if (operationResult.success) {
        _refreshTree();
      }
    }
  }

  Future<void> _showCreateFolderDialog() async {
    final result = await DialogUtils.showInputDialog(
      context: context,
      title: 'Create New Folder',
      labelText: 'Folder Name',
      hintText: 'Enter folder name',
      actionButtonText: 'Create',
    );

    if (result != null && mounted) {
      final operationResult = await FileOperationsUtils.createFolderWithConflictResolution(
        context: context,
        parentPath: widget.project.id,
        folderName: result,
      );

      if (operationResult.success) {
        _refreshTree();
      }
    }
  }

  void _refreshTree() {
    setState(() {
      // Increment refresh trigger to force FileTreeWidget to reload
      _refreshTrigger++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSearchBox(),
          _buildActionButtons(),
          Expanded(child: _buildFileTree()),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Container(
      padding: const EdgeInsets.all(8),
      height: 56,
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 12,
        ),
        decoration: InputDecoration(
          hintText: 'Search files...',
          hintStyle: TextStyle(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
          prefixIcon: Icon(
            Icons.search,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
          suffixIcon:
              _searchQuery.isNotEmpty
                  ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  )
                  : null,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          fillColor: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: Theme.of(
                context,
              ).colorScheme.outline.withValues(alpha: 0.3),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: Theme.of(
                context,
              ).colorScheme.outline.withValues(alpha: 0.3),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              icon: Icons.note_add,
              onPressed: _showCreateFileDialog,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildActionButton(
              icon: Icons.create_new_folder,
              onPressed: _showCreateFolderDialog,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildActionButton(
              icon: Icons.refresh,
              onPressed: _refreshTree,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
        ),
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        backgroundColor: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Icon(
        icon,
        color: Theme.of(context).colorScheme.onSurface,
        size: 18,
      ),
    );
  }

  Widget _buildFileTree() {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FileTreeWidget(
          key: ValueKey('${widget.project.id}_$_searchQuery'),
          project: widget.project,
          treeBuilder: _treeBuilder,
          onFileSelected: widget.onFileSelected,
          searchQuery: _searchQuery,
          refreshTrigger: _refreshTrigger,
        ),
      ),
    );
  }
}
