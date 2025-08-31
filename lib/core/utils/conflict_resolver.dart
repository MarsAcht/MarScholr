import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:app/core/theme/app_theme_extensions.dart';

enum ConflictResolution { cancel, overwrite, rename }

class ConflictInfo {
  final String path;
  final bool isDirectory;
  final DateTime? lastModified;
  final int? size;
  final String type; // 'file' or 'folder'

  ConflictInfo({
    required this.path,
    required this.isDirectory,
    this.lastModified,
    this.size,
  }) : type = isDirectory ? 'folder' : 'file';
}

class ConflictResolver {
  static Future<ConflictInfo?> checkConflict(String targetPath) async {
    final type = await FileSystemEntity.type(targetPath);
    if (type == FileSystemEntityType.notFound) return null;

    final isDir = type == FileSystemEntityType.directory;
    DateTime? modified;
    int? size;

    try {
      if (isDir) {
        final dir = Directory(targetPath);
        if (await dir.exists()) {
          final stat = await dir.stat();
          modified = stat.modified;
        }
      } else {
        final file = File(targetPath);
        if (await file.exists()) {
          final stat = await file.stat();
          modified = stat.modified;
          size = stat.size;
        }
      }
    } catch (_) {}

    return ConflictInfo(
      path: targetPath,
      isDirectory: isDir,
      lastModified: modified,
      size: size,
    );
  }

  static Future<ConflictResolution?> showConflictDialog({
    required BuildContext context,
    required ConflictInfo conflict,
    required String operationType, // create/move/rename
  }) async {
    final name = path.basename(conflict.path);
    final typeLabel = conflict.isDirectory ? 'folder' : 'file';

    return showDialog<ConflictResolution>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('A $typeLabel with the same name already exists'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'There is already a $typeLabel named "$name" in this location.',
            ),
            SizedBox(height: context.spacing.s),
            Container(
              padding: EdgeInsets.all(context.spacing.s),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a30),
                borderRadius: BorderRadius.circular(context.radius.m),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline.withValues(alpha: context.alpha.a30),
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
                  SizedBox(height: context.spacing.xxs),
                  if (conflict.lastModified != null)
                    Text(
                      'Modified: ${_formatDate(conflict.lastModified!)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                      ),
                    ),
                  if (conflict.size != null && !conflict.isDirectory)
                    Text(
                      'Size: ${_formatFileSize(conflict.size!)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: context.spacing.l),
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
            child: const Text('Create with New Name'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, ConflictResolution.overwrite),
            child: const Text('Replace Existing'),
          ),
        ],
      ),
    );
  }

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
      if (counter > 1000) {
        candidateName = '$nameWithoutExt (${DateTime.now().millisecondsSinceEpoch})$extension';
        break;
      }
    }
    
    return candidateName;
  }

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
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    int i = 0;
    double size = bytes.toDouble();
    while (size >= 1024 && i < suffixes.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(1)} ${suffixes[i]}';
  }
}
