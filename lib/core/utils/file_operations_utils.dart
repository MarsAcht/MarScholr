import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:app/features/projects/application/services/file_system_service.dart';
import 'package:app/core/utils/conflict_resolver.dart';
import 'package:app/core/utils/snackbar_utils.dart';

class FileOperationResult {
  final bool success;
  final String? filePath;
  final String? fileName;
  final String? error;

  FileOperationResult({
    required this.success,
    this.filePath,
    this.fileName,
    this.error,
  });

  FileOperationResult.success({this.filePath, this.fileName}) 
      : success = true, error = null;

  FileOperationResult.failure(this.error) 
      : success = false, filePath = null, fileName = null;
}

class FileOperationsUtils {
  static Future<FileOperationResult> createFileWithConflictResolution({
    required BuildContext context,
    required String parentPath,
    required String fileName,
    String content = '',
    bool showSuccessMessage = true,
  }) async {
    final targetPath = path.join(parentPath, fileName);
    final conflict = await ConflictResolver.checkConflict(targetPath);
    
    String finalFileName = fileName;
    String finalPath = targetPath;
    
    if (conflict != null) {
      if (!context.mounted) return FileOperationResult.failure('Context not mounted');
      
      final resolution = await ConflictResolver.showConflictDialog(
        context: context,
        conflict: conflict,
        operationType: 'create',
      );
      
      if (resolution == null || resolution == ConflictResolution.cancel) {
        return FileOperationResult.failure('Operation cancelled');
      }
      
      final resolvedName = await ConflictResolver.resolveConflict(
        resolution: resolution,
        targetPath: targetPath,
        originalName: fileName,
      );
      
      if (resolvedName == null) {
        return FileOperationResult.failure('Operation cancelled');
      }
      
      finalFileName = resolvedName;
      finalPath = path.join(parentPath, finalFileName);
    }
    
    final fileSystemService = FileSystemService();
    final success = await fileSystemService.writeFile(finalPath, content);
    
    if (success) {
      if (showSuccessMessage && context.mounted) {
        SnackBarUtils.showSuccess(context, 'File "$finalFileName" created');
      }
      return FileOperationResult.success(
        filePath: finalPath,
        fileName: finalFileName,
      );
    } else {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Failed to create file "$finalFileName"');
      }
      return FileOperationResult.failure('Failed to create file');
    }
  }

  static Future<FileOperationResult> createFolderWithConflictResolution({
    required BuildContext context,
    required String parentPath,
    required String folderName,
    bool showSuccessMessage = true,
  }) async {
    final targetPath = path.join(parentPath, folderName);
    final conflict = await ConflictResolver.checkConflict(targetPath);
    
    String finalFolderName = folderName;
    String finalPath = targetPath;
    
    if (conflict != null) {
      if (!context.mounted) return FileOperationResult.failure('Context not mounted');
      
      final resolution = await ConflictResolver.showConflictDialog(
        context: context,
        conflict: conflict,
        operationType: 'create',
      );
      
      if (resolution == null || resolution == ConflictResolution.cancel) {
        return FileOperationResult.failure('Operation cancelled');
      }
      
      final resolvedName = await ConflictResolver.resolveConflict(
        resolution: resolution,
        targetPath: targetPath,
        originalName: folderName,
      );
      
      if (resolvedName == null) {
        return FileOperationResult.failure('Operation cancelled');
      }
      
      finalFolderName = resolvedName;
      finalPath = path.join(parentPath, finalFolderName);
    }
    
    final fileSystemService = FileSystemService();
    final success = await fileSystemService.createDirectory(finalPath);
    
    if (success) {
      if (showSuccessMessage && context.mounted) {
        SnackBarUtils.showSuccess(context, 'Folder "$finalFolderName" created');
      }
      return FileOperationResult.success(
        filePath: finalPath,
        fileName: finalFolderName,
      );
    } else {
      if (context.mounted) {
        SnackBarUtils.showError(context, 'Failed to create folder "$finalFolderName"');
      }
      return FileOperationResult.failure('Failed to create folder');
    }
  }

  static Future<FileOperationResult> renameWithConflictResolution({
    required BuildContext context,
    required String oldPath,
    required String newName,
    required bool isDirectory,
    bool showSuccessMessage = true,
  }) async {
    final parentPath = path.dirname(oldPath);
    final targetPath = path.join(parentPath, newName);
    
    final conflict = await ConflictResolver.checkConflict(targetPath);
    
    String finalName = newName;
    String finalPath = targetPath;
    
    if (conflict != null) {
      if (!context.mounted) return FileOperationResult.failure('Context not mounted');
      
      final resolution = await ConflictResolver.showConflictDialog(
        context: context,
        conflict: conflict,
        operationType: 'rename',
      );
      
      if (resolution == null || resolution == ConflictResolution.cancel) {
        return FileOperationResult.failure('Operation cancelled');
      }
      
      final resolvedName = await ConflictResolver.resolveConflict(
        resolution: resolution,
        targetPath: targetPath,
        originalName: newName,
      );
      
      if (resolvedName == null) {
        return FileOperationResult.failure('Operation cancelled');
      }
      
      finalName = resolvedName;
      finalPath = path.join(parentPath, finalName);
    }
    
    final fileSystemService = FileSystemService();
    bool success = false;
    
    if (isDirectory) {
      final result = await fileSystemService.renameFolder(oldPath: oldPath, newName: finalName);
      success = result.success;
      if (success) {
        return FileOperationResult.success(filePath: result.newPath ?? finalPath, fileName: finalName);
      }
    } else {
      final result = await fileSystemService.renameFile(oldPath: oldPath, newName: finalName);
      success = result.success;
      if (success) {
        return FileOperationResult.success(filePath: result.newPath ?? finalPath, fileName: finalName);
      }
    }
    
    if (context.mounted) {
      SnackBarUtils.showError(context, 'Failed to rename to "$finalName"');
    }
    return FileOperationResult.failure('Failed to rename');
  }
}

