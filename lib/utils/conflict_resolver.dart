import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

enum ConflictResolution {
  rename,      // Auto-rename with suffix (e.g., "file (1).txt")
  overwrite,   // Replace existing file/folder
  cancel,      // Cancel the operation
}

class ConflictInfo {
  final String conflictPath;
  final bool isDirectory;
  final DateTime? lastModified;
  final int? size;

  ConflictInfo({
    required this.conflictPath,
    required this.isDirectory,
    this.lastModified,
    this.size,
  });

  String get name => path.basename(conflictPath);
  String get type => isDirectory ? 'folder' : 'file';
}

class ConflictResolver {
  /// Checks if a file or folder already exists at the given path
  static Future<ConflictInfo?> checkConflict(String targetPath) async {
    final entity = FileSystemEntity.typeSync(targetPath);
    
    if (entity == FileSystemEntityType.notFound) {
      return null; // No conflict
    }

    final isDirectory = entity == FileSystemEntityType.directory;
    FileStat? stat;
    
    try {
      stat = await (isDirectory 
          ? Directory(targetPath).stat() 
          : File(targetPath).stat());
    } catch (e) {
      // If we can't get stats, still report the conflict
    }

    return ConflictInfo(
      conflictPath: targetPath,
      isDirectory: isDirectory,
      lastModified: stat?.modified,
      size: stat?.size,
    );
  }

  /// Shows a conflict resolution dialog to the user
  static Future<ConflictResolution?> showConflictDialog({
    required BuildContext context,
    required ConflictInfo conflict,
    required String operationType, // "create", "rename", "move"
  }) async {
    return showDialog<ConflictResolution>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${conflict.type.capitalize()} Already Exists'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A ${conflict.type} named "${conflict.name}" already exists in this location.',
              style: const TextStyle(fontSize: 14),
            ),
            if (conflict.lastModified != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Existing ${conflict.type}:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Modified: ${_formatDate(conflict.lastModified!)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    if (conflict.size != null && !conflict.isDirectory)
                      Text(
                        'Size: ${_formatFileSize(conflict.size!)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'What would you like to do?',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, ConflictResolution.cancel),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, ConflictResolution.rename),
            child: Text('Create with New Name'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, ConflictResolution.overwrite),
            child: Text('Replace Existing'),
          ),
        ],
      ),
    );
  }

  /// Generates a unique name by adding a suffix like " (1)", " (2)", etc.
  static Future<String> generateUniqueName(String basePath, String originalName) async {
    final dir = path.dirname(basePath);
    final extension = path.extension(originalName);
    final nameWithoutExt = path.basenameWithoutExtension(originalName);
    
    String candidateName = originalName;
    String candidatePath = path.join(dir, candidateName);
    int counter = 1;
    
    while (await FileSystemEntity.type(candidatePath) != FileSystemEntityType.notFound) {
      if (extension.isNotEmpty) {
        candidateName = '$nameWithoutExt ($counter)$extension';
      } else {
        candidateName = '$nameWithoutExt ($counter)';
      }
      candidatePath = path.join(dir, candidateName);
      counter++;
      
      // Safety check to prevent infinite loops
      if (counter > 1000) {
        candidateName = '$nameWithoutExt (${DateTime.now().millisecondsSinceEpoch})$extension';
        break;
      }
    }
    
    return candidateName;
  }

  /// Resolves a conflict by executing the chosen resolution strategy
  static Future<String?> resolveConflict({
    required ConflictResolution resolution,
    required String targetPath,
    required String originalName,
  }) async {
    switch (resolution) {
      case ConflictResolution.cancel:
        return null;
      case ConflictResolution.overwrite:
        return originalName;
      case ConflictResolution.rename:
        final uniqueName = await generateUniqueName(targetPath, originalName);
        return uniqueName;
    }
  }

  static String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} minutes ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  static String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}