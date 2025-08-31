import 'package:flutter/material.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/data/repositories/file_system_repository.dart';
import 'package:app/core/utils/dialog_utils.dart';
import 'package:app/core/utils/file_operations_utils.dart';
import 'file_tree/file_tree_widget.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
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
  late final FileTreeBuilder _treeBuilder;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _refreshTrigger = 0;

  @override
  void initState() {
    super.initState();
    _repository = LocalFileSystemRepository();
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
      padding: EdgeInsets.all(context.spacing.xs),
      height: context.sizes.toolbarHeight,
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
            ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
          ),
          prefixIcon: Icon(
            Icons.search,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
          ),
          suffixIcon:
              _searchQuery.isNotEmpty
                  ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                    ),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  )
                  : null,
          isDense: true,
          contentPadding: EdgeInsets.symmetric(vertical: context.spacing.xs),
          fillColor: Theme.of(
            context,
          ).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a10),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(context.radius.m),
            borderSide: BorderSide(
              color: Theme.of(
                context,
              ).colorScheme.outline.withValues(alpha: context.alpha.a30),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(context.radius.m),
            borderSide: BorderSide(
              color: Theme.of(
                context,
              ).colorScheme.outline.withValues(alpha: context.alpha.a30),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(context.radius.m),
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
      padding: EdgeInsets.symmetric(horizontal: context.spacing.xs, vertical: context.spacing.xxs),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              icon: Icons.note_add,
              onPressed: _showCreateFileDialog,
            ),
          ),
          SizedBox(width: context.spacing.xs),
          Expanded(
            child: _buildActionButton(
              icon: Icons.create_new_folder,
              onPressed: _showCreateFolderDialog,
            ),
          ),
          SizedBox(width: context.spacing.xs),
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
        padding: EdgeInsets.symmetric(vertical: context.spacing.s),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: context.alpha.a30),
        ),
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        backgroundColor: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.radius.m)),
      ),
      onPressed: onPressed,
      child: Icon(
        icon,
        color: Theme.of(context).colorScheme.onSurface,
        size: context.sizes.iconM,
      ),
    );
  }

  Widget _buildFileTree() {
    return Container(
      margin: EdgeInsets.all(context.spacing.xs),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a10),
        borderRadius: BorderRadius.circular(context.radius.m),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: context.alpha.a30),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: context.alpha.a20),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(context.radius.m),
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
