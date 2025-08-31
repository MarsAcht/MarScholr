import 'dart:io';
import 'package:flutter/material.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:app/features/projects/application/services/file_system_service.dart';

class PathSelector extends StatefulWidget {
  final Function(String) onPathSelected;
  final Function() onCancel;

  const PathSelector({
    super.key,
    required this.onPathSelected,
    required this.onCancel,
  });

  @override
  State<PathSelector> createState() => _PathSelectorState();
}

class _PathSelectorState extends State<PathSelector> {
  String? _selectedPath;
  final FileSystemService _fileSystemService = FileSystemService();
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSavedPath();
  }

  Future<void> _loadSavedPath() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final savedPath = await _fileSystemService.getProjectsRootPath();

      setState(() {
        _selectedPath = savedPath;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Failed to load saved path: $e";
      });
    }
  }

  Future<void> _selectDirectory() async {
    try {
      String? directoryPath = await FilePicker.platform.getDirectoryPath();

      if (directoryPath == null) {
        // 用户取消了选择
        return;
      }

      // Verify we can actually access this directory
      try {
        final dir = Directory(directoryPath);
        await dir.list().first;
      } catch (e) {
        // On macOS this could be a permission issue
        setState(() {
          _errorMessage =
              "Permission denied to access this directory. Please select another directory or grant the app permission to access files.";
        });
        return;
      }

      setState(() {
        _selectedPath = directoryPath;
        _errorMessage = null;
      });
    } catch (e) {
      debugPrint('Error selecting directory: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error selecting directory: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.spacing.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Projects Directory',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: context.spacing.m),
          Text(
            'Choose a directory where your LaTeX projects are stored or where you want to create new ones.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          SizedBox(height: context.spacing.xs),
          if (_errorMessage != null)
            Container(
              padding: EdgeInsets.all(context.spacing.s),
              margin: EdgeInsets.only(bottom: context.spacing.m),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.error.withValues(alpha: context.alpha.a10),
                borderRadius: BorderRadius.circular(context.radius.m),
                border: Border.all(
                  color: Theme.of(context).colorScheme.error,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  SizedBox(width: context.spacing.s),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: context.spacing.m),
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Container(
                padding: EdgeInsets.all(context.spacing.s),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(context.radius.m),
                  border: Border.all(
                    color: Theme.of(context).dividerColor,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedPath ?? 'No directory selected',
                        style: TextStyle(
                          color:
                              _selectedPath == null
                                  ? Theme.of(
                                    context,
                                  ).colorScheme.onSurface.withValues(alpha: context.alpha.a40)
                                  : Theme.of(context).colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.folder_open),
                      tooltip: 'Select Directory',
                      onPressed: _selectDirectory,
                    ),
                  ],
                ),
              ),
          SizedBox(height: context.spacing.m),
          if (_selectedPath != null)
            Text(
              'Selected directory contains:',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          if (_selectedPath != null)
            FutureBuilder<List<FileSystemEntity>>(
              future: Directory(_selectedPath!).list().toList().catchError((
                error,
              ) {
                setState(() {
                  _errorMessage =
                      "Cannot access directory: Permission denied. Please select another directory.";
                });
                return <FileSystemEntity>[];
              }),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Error: ${snapshot.error}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        onPressed: () {
                          setState(() {
                            // Force refresh
                          });
                        },
                      ),
                    ],
                  );
                }

                final entities = snapshot.data ?? [];
                final dirs = entities.whereType<Directory>().toList();

                if (dirs.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: context.spacing.xs),
                    child: const Text('No directories found. You can create new projects here.'),
                  );
                }

                return Container(
                  height: 150,
                  margin: EdgeInsets.symmetric(vertical: context.spacing.xs),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).dividerColor.withValues(alpha: context.alpha.a50),
                    ),
                    borderRadius: BorderRadius.circular(context.radius.m),
                  ),
                  child: ListView.builder(
                    itemCount: dirs.length > 5 ? 5 : dirs.length,
                    itemBuilder: (context, index) {
                      final dir = dirs[index];
                      final dirName = path.basename(dir.path);

                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.folder),
                        title: Text(dirName),
                        subtitle: FutureBuilder<List<FileSystemEntity>>(
                          future:
                              dir
                                  .list()
                                  .where(
                                    (e) =>
                                        e is File &&
                                        path.extension(e.path).toLowerCase() ==
                                            '.tex',
                                  )
                                  .toList(),
                          builder: (context, fileSnapshot) {
                            if (fileSnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Text('Scanning...');
                            }

                            final texFiles = fileSnapshot.data ?? [];
                            return Text(
                              '${texFiles.length} .tex ${texFiles.length == 1 ? 'file' : 'files'}',
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: widget.onCancel,
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 16),
              ElevatedButton(
                onPressed:
                    _selectedPath == null
                        ? null
                        : () async {
                          await _fileSystemService.setProjectsRootPath(
                            _selectedPath!,
                          );
                          if (context.mounted) {
                            widget.onPathSelected(_selectedPath!);
                          }
                        },
                child: const Text('Confirm Selection'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
