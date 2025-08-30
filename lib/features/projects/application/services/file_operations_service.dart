import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:app/features/projects/data/repositories/file_system_repository.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/errors/file_system_exceptions.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/core/services/app_directories_service.dart';

class FileOperationsService {
  final FileSystemRepository _repository;
  final AppDirectoriesService _appDirs = AppDirectoriesService();
  
  static const List<String> supportedFileExtensions = [
    '.tex', '.txt', '.md', '.json', '.yaml', '.css', '.html', '.js'
  ];
  
  FileOperationsService(this._repository);
  
  Future<Result<String?>> getProjectsRootPath() async {
    final result = await _appDirs.getProjectsDirectory();
    if (result.isFailure) {
      return Failure(result.error!);
    }
    return Success(result.data);
  }
  
  Future<Result<void>> setProjectsRootPath(String projectPath) async {
    return _appDirs.setCustomProjectsDirectory(projectPath);
  }
  
  Future<Result<bool>> validatePath(String dirPath) async {
    final existsResult = await _repository.exists(dirPath);
    if (existsResult.isFailure) {
      return Failure(existsResult.error!);
    }
    return Success(existsResult.data ?? false);
  }
  
  Future<Result<List<Project>>> getProjects() async {
    try {
      final rootResult = await _appDirs.getProjectsDirectory();
      if (rootResult.isFailure) {
        return Failure(rootResult.error!);
      }
      final rootPath = rootResult.data!;
      final entitiesResult = await _repository.listDirectory(rootPath);
      if (entitiesResult.isFailure) {
        return Failure(entitiesResult.error!);
      }
      final entities = entitiesResult.data ?? [];
      final projects = <Project>[];
      
      for (final entity in entities) {
        if (entity is Directory) {
          final projectPath = entity.path;
          final statResult = await _repository.getFileStat(projectPath);
          if (statResult.isFailure) continue;
          final stat = statResult.data!;
          
          final docs = <Document>[];
          try {
            final contents = await entity.list(recursive: false).toList();
            for (final item in contents) {
              if (item is File && supportedFileExtensions.contains(path.extension(item.path).toLowerCase())) {
                final contentResult = await _repository.readFile(item.path);
                if (contentResult.isSuccess) {
                  docs.add(Document(
                    id: item.path,
                    title: path.basenameWithoutExtension(item.path),
                    createdAt: stat.changed,
                    lastModified: stat.modified,
                    file: GeneralFile(
                      content: contentResult.data ?? '',
                      fileType: path.extension(item.path).replaceFirst('.', ''),
                    ),
                    filename: path.basename(item.path),
                  ));
                }
              }
            }
          } catch (_) {}
          
          projects.add(Project(
            id: projectPath,
            title: path.basename(projectPath),
            createdAt: stat.changed,
            lastModified: stat.modified,
            documents: docs,
          ));
        }
      }

      // If no subdirectories detected, consider the root itself as a project when it contains supported files
      if (projects.isEmpty) {
        try {
          final rootDir = Directory(rootPath);
          final contents = await rootDir.list(recursive: false).toList();
          final docs = <Document>[];
          for (final item in contents) {
            if (item is File && supportedFileExtensions.contains(path.extension(item.path).toLowerCase())) {
              final contentResult = await _repository.readFile(item.path);
              if (contentResult.isSuccess) {
                final stat = await item.stat();
                docs.add(Document(
                  id: item.path,
                  title: path.basenameWithoutExtension(item.path),
                  createdAt: stat.changed,
                  lastModified: stat.modified,
                  file: GeneralFile(
                    content: contentResult.data ?? '',
                    fileType: path.extension(item.path).replaceFirst('.', ''),
                  ),
                  filename: path.basename(item.path),
                ));
              }
            }
          }
          if (docs.isNotEmpty) {
            final rootStat = await _repository.getFileStat(rootPath);
            final rs = rootStat.isSuccess ? rootStat.data! : null;
            projects.add(Project(
              id: rootPath,
              title: path.basename(rootPath),
              createdAt: rs?.changed ?? DateTime.now(),
              lastModified: rs?.modified ?? DateTime.now(),
              documents: docs,
            ));
          }
        } catch (_) {}
      }
      
      return Success(projects);
    } catch (e) {
      return Failure('Failed to list projects: $e');
    }
  }
  
  Future<Result<Project>> createProject(String projectName, String rootPath) async {
    try {
      final projectPath = path.join(rootPath, projectName);
      final existsResult = await _repository.exists(projectPath);
      if (existsResult.isSuccess && (existsResult.data ?? false)) {
        return Failure('Project already exists');
      }
      final createResult = await _repository.createDirectory(projectPath);
      if (createResult.isFailure) {
        return Failure(createResult.error!);
      }
      final statResult = await _repository.getFileStat(projectPath);
      if (statResult.isFailure) {
        return Failure(statResult.error!);
      }
      final stat = statResult.data!;
      return Success(Project(
        id: projectPath,
        title: projectName,
        createdAt: stat.changed,
        lastModified: stat.modified,
        documents: [],
      ));
    } catch (e) {
      return Failure('Failed to create project: $e');
    }
  }
  
  Future<Result<Document>> createDocument(String projectPath, String documentName) async {
    try {
      final filePath = path.join(projectPath, documentName);
      final existsResult = await _repository.exists(filePath);
      if (existsResult.isSuccess && (existsResult.data ?? false)) {
        return Failure('File already exists');
      }
      final writeResult = await _repository.writeFile(filePath, '');
      if (writeResult.isFailure) {
        return Failure(writeResult.error!);
      }
      final statResult = await _repository.getFileStat(filePath);
      if (statResult.isFailure) {
        return Failure(statResult.error!);
      }
      final stat = statResult.data!;
      return Success(Document(
        id: filePath,
        title: path.basenameWithoutExtension(filePath),
        createdAt: stat.changed,
        lastModified: stat.modified,
        file: GeneralFile(content: '', fileType: path.extension(filePath).replaceFirst('.', '')),
        filename: path.basename(filePath),
      ));
    } catch (e) {
      return Failure('Failed to create document: $e');
    }
  }
  
  Future<Result<void>> moveFile(String sourcePath, String targetDirPath) async {
    try {
      final fileName = path.basename(sourcePath);
      final targetPath = path.join(targetDirPath, fileName);
      
      final existsResult = await _repository.exists(sourcePath);
      if (existsResult.isFailure || !(existsResult.data ?? false)) {
        return Failure('Source file not found', exception: PathNotFoundException(sourcePath));
      }
      
      final targetExists = await _repository.exists(targetPath);
      if (targetExists.isSuccess && (targetExists.data ?? false)) {
        return Failure('Target file already exists');
      }
      
      final result = await _repository.moveFile(sourcePath, targetPath);
      if (result.isFailure) {
        return Failure(result.error!);
      }
      
      return const Success(null);
    } catch (e) {
      return Failure('Failed to move file: $e');
    }
  }
  
  Future<Result<void>> renameFile(String oldPath, String newName) async {
    try {
      final newPath = path.join(path.dirname(oldPath), newName);
      final existsResult = await _repository.exists(oldPath);
      if (existsResult.isFailure || !(existsResult.data ?? false)) {
        return Failure('Source file not found', exception: PathNotFoundException(oldPath));
      }
      final targetExists = await _repository.exists(newPath);
      if (targetExists.isSuccess && (targetExists.data ?? false)) {
        return Failure('Target file already exists');
      }
      final result = await _repository.moveFile(oldPath, newPath);
      if (result.isFailure) {
        return Failure(result.error!);
      }
      return const Success(null);
    } catch (e) {
      return Failure('Failed to rename file: $e');
    }
  }
}
