import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:app/core/errors/file_system_exceptions.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/services/app_directories_service.dart';

/// Repository interface for file system operations
abstract class FileSystemRepository {
  Future<Result<bool>> exists(String path);
  Future<Result<String>> readFile(String filePath);
  Future<Result<void>> writeFile(String filePath, String content);
  Future<Result<void>> deleteFile(String filePath);
  Future<Result<void>> deleteDirectory(String dirPath);
  Future<Result<void>> createDirectory(String dirPath);
  Future<Result<List<FileSystemEntity>>> listDirectory(String dirPath, {bool recursive = false});
  Future<Result<FileStat>> getFileStat(String filePath);
  Future<Result<void>> moveFile(String sourcePath, String targetPath);
  Future<Result<void>> copyFile(String sourcePath, String targetPath);
}

/// Local file system implementation using dart:io with app directory restrictions
class LocalFileSystemRepository implements FileSystemRepository {
  final AppDirectoriesService _appDirs = AppDirectoriesService();
  
  @override
  Future<Result<bool>> exists(String path) async {
    try {
      final entity = FileSystemEntity.typeSync(path);
      final exists = entity != FileSystemEntityType.notFound;
      return Success(exists);
    } catch (e) {
      return Failure('Failed to check if path exists: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<String>> readFile(String filePath) async {
    // Validate path is within app directories
    if (!await _appDirs.isPathAllowed(filePath)) {
      // For backwards compatibility, allow reading if file exists 
      // TODO: Remove this once all projects are migrated to app directories
      final file = File(filePath);
      if (!await file.exists()) {
        return const Failure('File path is outside allowed app directories');
      }
    }
    
    try {
      final file = File(filePath);
      
      if (!await file.exists()) {
        return Failure('File not found', exception: PathNotFoundException(filePath));
      }
      
      final content = await file.readAsString();
      return Success(content);
    } catch (e) {
      if (e is FileSystemException) {
        return Failure(e.toString(), exception: e);
      }
      return Failure('Failed to read file: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> writeFile(String filePath, String content) async {
    // Validate path is within app directories
    if (!await _appDirs.isPathAllowed(filePath)) {
      // For backwards compatibility, still allow writing to existing locations
      // but warn that this should be migrated
      debugPrint('Warning: Writing to path outside app directories: $filePath');
    }
    
    try {
      final file = File(filePath);
      await file.writeAsString(content);
      return const Success(null);
    } catch (e) {
      return Failure('Failed to write file: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      
      if (!await file.exists()) {
        return Failure('File not found', exception: PathNotFoundException(filePath));
      }
      
      await file.delete();
      return const Success(null);
    } catch (e) {
      return Failure('Failed to delete file: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> deleteDirectory(String dirPath) async {
    try {
      final directory = Directory(dirPath);
      
      if (!await directory.exists()) {
        return Failure('Directory not found', exception: PathNotFoundException(dirPath));
      }
      
      debugPrint('🗑️ Repository: Deleting directory: $dirPath');
      
      // List contents before deletion for debugging
      try {
        final contents = await directory.list(recursive: true).toList();
        debugPrint('📁 Directory contains ${contents.length} items');
        for (final item in contents.take(5)) { // Log first 5 items
          debugPrint('  - ${item.path}');
        }
        if (contents.length > 5) {
          debugPrint('  - ... and ${contents.length - 5} more items');
        }
      } catch (e) {
        debugPrint('⚠️ Could not list directory contents: $e');
      }
      
      // Perform the deletion
      await directory.delete(recursive: true);
      
      // Verify deletion
      final stillExists = await directory.exists();
      if (stillExists) {
        return Failure('Directory still exists after deletion attempt');
      }
      
      debugPrint('✅ Repository: Directory successfully deleted: $dirPath');
      return const Success(null);
    } catch (e) {
      debugPrint('❌ Repository: Failed to delete directory: $e');
      return Failure('Failed to delete directory: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> createDirectory(String dirPath) async {
    try {
      final directory = Directory(dirPath);
      await directory.create(recursive: true);
      return const Success(null);
    } catch (e) {
      return Failure('Failed to create directory: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<List<FileSystemEntity>>> listDirectory(String dirPath, {bool recursive = false}) async {
    try {
      final directory = Directory(dirPath);
      
      if (!await directory.exists()) {
        return Failure('Directory not found', exception: PathNotFoundException(dirPath));
      }
      
      final entities = await directory.list(recursive: recursive).toList();
      return Success(entities);
    } catch (e) {
      return Failure('Failed to list directory: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<FileStat>> getFileStat(String filePath) async {
    try {
      // Support both files and directories
      final file = File(filePath);
      final dir = Directory(filePath);
      FileStat stat;
      if (await file.exists()) {
        stat = await file.stat();
      } else if (await dir.exists()) {
        stat = await dir.stat();
      } else {
        return Failure('Path not found', exception: PathNotFoundException(filePath));
      }
      return Success(stat);
    } catch (e) {
      return Failure('Failed to get file stats: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> moveFile(String sourcePath, String targetPath) async {
    try {
      // Check if source exists and determine if it's a file or directory
      final sourceType = await FileSystemEntity.type(sourcePath);
      
      if (sourceType == FileSystemEntityType.notFound) {
        return Failure('Source file not found', exception: PathNotFoundException(sourcePath));
      }
      
      // Check if target already exists
      final targetType = await FileSystemEntity.type(targetPath);
      if (targetType != FileSystemEntityType.notFound) {
        return Failure('Target file already exists');
      }
      
      // Ensure target directory exists
      final targetDir = path.dirname(targetPath);
      final targetDirectory = Directory(targetDir);
      if (!await targetDirectory.exists()) {
        await targetDirectory.create(recursive: true);
      }
      
      // Handle both files and directories
      if (sourceType == FileSystemEntityType.directory) {
        final sourceDirectory = Directory(sourcePath);
        await sourceDirectory.rename(targetPath);
      } else {
        final sourceFile = File(sourcePath);
        await sourceFile.rename(targetPath);
      }
      
      return const Success(null);
    } catch (e) {
      return Failure('Failed to move file: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> copyFile(String sourcePath, String targetPath) async {
    try {
      final sourceFile = File(sourcePath);
      
      if (!await sourceFile.exists()) {
        return Failure('Source file not found', exception: PathNotFoundException(sourcePath));
      }
      
      // Ensure target directory exists
      final targetDir = path.dirname(targetPath);
      final targetDirectory = Directory(targetDir);
      if (!await targetDirectory.exists()) {
        await targetDirectory.create(recursive: true);
      }
      
      await sourceFile.copy(targetPath);
      return const Success(null);
    } catch (e) {
      return Failure('Failed to copy file: $e', exception: e as Exception?);
    }
  }
}
