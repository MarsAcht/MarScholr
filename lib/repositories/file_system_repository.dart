import 'dart:io';
import 'package:path/path.dart' as path;
import '../core/errors/file_system_exceptions.dart';
import '../core/result/result.dart';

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

/// Local file system implementation using dart:io
class LocalFileSystemRepository implements FileSystemRepository {
  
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
      
      await directory.delete(recursive: true);
      return const Success(null);
    } catch (e) {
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
      final file = File(filePath);
      
      if (!await file.exists()) {
        return Failure('File not found', exception: PathNotFoundException(filePath));
      }
      
      final stat = await file.stat();
      return Success(stat);
    } catch (e) {
      return Failure('Failed to get file stats: $e', exception: e as Exception?);
    }
  }
  
  @override
  Future<Result<void>> moveFile(String sourcePath, String targetPath) async {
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
      
      await sourceFile.rename(targetPath);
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