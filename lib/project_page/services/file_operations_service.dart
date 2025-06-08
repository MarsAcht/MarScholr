import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import '../repositories/file_system_repository.dart';
import '../../core/result/result.dart';
import '../../core/errors/file_system_exceptions.dart';
import '../models/project.dart';
import '../../editor_page/models/document.dart';
import '../../shared/services/app_directories_service.dart';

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
    // For app directories, we don't allow setting custom paths
    // The projects directory is managed by the app directories service
    return const Success(null);
  }
  
  Future<Result<bool>> validatePath(String dirPath) async {
    // For backwards compatibility during migration, be more permissive
    // Only reject paths that clearly don't exist or can't be accessed
    final existsResult = await _repository.exists(dirPath);
    if (existsResult.isFailure) {
      return Failure(existsResult.error!);
    }
    
    if (!existsResult.data!) {
      return const Failure('Path does not exist');
    }
    
    final listResult = await _repository.listDirectory(dirPath);
    if (listResult.isFailure) {
      return const Failure('Access denied to directory');
    }
    
    return const Success(true);
  }
  
  Future<Result<List<Project>>> getProjects() async {
    final rootPathResult = await getProjectsRootPath();
    if (rootPathResult.isFailure || rootPathResult.data == null) {
      return const Success([]);
    }
    
    final rootPath = rootPathResult.data!;
    final validateResult = await validatePath(rootPath);
    if (validateResult.isFailure) {
      return const Success([]);
    }
    
    final listResult = await _repository.listDirectory(rootPath);
    if (listResult.isFailure) {
      return Failure(listResult.error!);
    }
    
    final projects = <Project>[];
    final directories = listResult.data!.whereType<Directory>();
    
    for (final dir in directories) {
      final projectResult = await _createProjectFromDirectory(dir.path);
      if (projectResult.isSuccess && projectResult.data != null) {
        projects.add(projectResult.data!);
      }
    }
    
    return Success(projects);
  }
  
  Future<Result<Project?>> _createProjectFromDirectory(String dirPath) async {
    final listResult = await _repository.listDirectory(dirPath);
    if (listResult.isFailure) {
      return Success(null);
    }
    
    final texFiles = listResult.data!
        .whereType<File>()
        .where((file) => path.extension(file.path).toLowerCase() == '.tex')
        .toList();
    
    if (texFiles.isEmpty) {
      return Success(null);
    }
    
    final dirName = path.basename(dirPath);
    final lastModified = await _getLatestModificationDate(dirPath);
    final documents = await _getProjectDocuments(dirPath);
    
    final project = Project(
      id: dirPath,
      title: dirName,
      createdAt: lastModified.data ?? DateTime.now(),
      lastModified: lastModified.data ?? DateTime.now(),
      documents: documents.data ?? [],
      mainDocument: texFiles.isNotEmpty ? texFiles.first.path : null,
    );
    
    return Success(project);
  }
  
  Future<Result<DateTime>> _getLatestModificationDate(String dirPath) async {
    DateTime latestDate = DateTime(1970);
    
    final listResult = await _repository.listDirectory(dirPath, recursive: true);
    if (listResult.isFailure) {
      return Success(DateTime.now());
    }
    
    final files = listResult.data!.whereType<File>();
    for (final file in files) {
      final statResult = await _repository.getFileStat(file.path);
      if (statResult.isSuccess) {
        final stat = statResult.data!;
        if (stat.modified.isAfter(latestDate)) {
          latestDate = stat.modified;
        }
      }
    }
    
    return Success(latestDate.isAfter(DateTime(1980)) ? latestDate : DateTime.now());
  }
  
  Future<Result<List<Document>>> _getProjectDocuments(String projectPath) async {
    final documents = <Document>[];
    
    final listResult = await _repository.listDirectory(projectPath, recursive: true);
    if (listResult.isFailure) {
      return Success(documents);
    }
    
    final supportedFiles = listResult.data!
        .whereType<File>()
        .where((file) => supportedFileExtensions.contains(
            path.extension(file.path).toLowerCase()))
        .toList();
    
    for (final file in supportedFiles) {
      final documentResult = await _createDocumentFromFile(file, projectPath);
      if (documentResult.isSuccess) {
        documents.add(documentResult.data!);
      }
    }
    
    return Success(documents);
  }
  
  Future<Result<Document>> _createDocumentFromFile(File file, String projectPath) async {
    final filePath = file.path;
    final fileName = path.basename(filePath);
    final relativePath = path.relative(filePath, from: projectPath);
    
    String title;
    if (path.dirname(relativePath) == '.') {
      title = path.basenameWithoutExtension(fileName);
    } else {
      final dirName = path.basename(path.dirname(filePath));
      title = '$dirName/${path.basenameWithoutExtension(fileName)}';
    }
    
    final contentResult = await _repository.readFile(filePath);
    final statResult = await _repository.getFileStat(filePath);
    
    final content = contentResult.data ?? '';
    final stat = statResult.data;
    final now = DateTime.now();
    
    final document = Document(
      id: filePath,
      title: title,
      createdAt: stat?.changed ?? now,
      lastModified: stat?.modified ?? now,
      file: GeneralFile(
        content: content,
        fileType: path.extension(fileName).replaceFirst('.', ''),
      ),
      filename: fileName,
    );
    
    return Success(document);
  }
  
  Future<Result<Project>> createProject(String projectName, String rootPath) async {
    // Get the project path within app directories
    final projectPathResult = await _appDirs.getProjectPath(projectName);
    if (projectPathResult.isFailure) {
      return Failure(projectPathResult.error!);
    }
    
    final projectPath = projectPathResult.data!;
    
    final existsResult = await _repository.exists(projectPath);
    if (existsResult.data == true) {
      return Failure('Project already exists', exception: FileAlreadyExistsException(projectPath));
    }
    
    final createDirResult = await _repository.createDirectory(projectPath);
    if (createDirResult.isFailure) {
      return Failure(createDirResult.error!);
    }
    
    final mainFilePath = path.join(projectPath, 'main.tex');
    final mainFileContent = _generateMainTexContent(projectName);
    
    final writeResult = await _repository.writeFile(mainFilePath, mainFileContent);
    if (writeResult.isFailure) {
      return Failure(writeResult.error!);
    }
    
    final now = DateTime.now();
    final project = Project(
      id: projectPath,
      title: projectName,
      createdAt: now,
      lastModified: now,
      documents: [
        Document(
          id: mainFilePath,
          title: projectName,
          createdAt: now,
          lastModified: now,
          file: GeneralFile(content: mainFileContent, fileType: 'tex'),
          filename: 'main.tex',
        )
      ],
      mainDocument: mainFilePath,
    );
    
    return Success(project);
  }
  
  Future<Result<Document>> createDocument(String projectPath, String documentName, {String fileType = 'tex'}) async {
    if (!supportedFileExtensions.contains('.$fileType')) {
      return Failure('Unsupported file type: $fileType', 
          exception: InvalidFileTypeException(fileType));
    }
    
    final fileName = '$documentName.$fileType';
    final filePath = path.join(projectPath, fileName);
    
    final existsResult = await _repository.exists(filePath);
    if (existsResult.data == true) {
      return Failure('Document already exists', exception: FileAlreadyExistsException(filePath));
    }
    
    final content = _generateFileContent(documentName, fileType);
    final writeResult = await _repository.writeFile(filePath, content);
    if (writeResult.isFailure) {
      return Failure(writeResult.error!);
    }
    
    final now = DateTime.now();
    final document = Document(
      id: filePath,
      title: documentName,
      createdAt: now,
      lastModified: now,
      file: GeneralFile(content: content, fileType: fileType),
      filename: fileName,
    );
    
    return Success(document);
  }
  
  Future<Result<void>> moveFile(String sourcePath, String targetDirPath) async {
    // During migration period, allow moves but warn about non-app directories
    if (!await _appDirs.isPathAllowed(sourcePath)) {
      debugPrint('Warning: Moving file from outside app directories: $sourcePath');
    }
    if (!await _appDirs.isPathAllowed(targetDirPath)) {
      debugPrint('Warning: Moving file to outside app directories: $targetDirPath');
    }
    
    final fileName = path.basename(sourcePath);
    final targetPath = path.join(targetDirPath, fileName);
    
    if (sourcePath == targetPath) {
      return const Success(null);
    }
    
    final targetExistsResult = await _repository.exists(targetPath);
    if (targetExistsResult.data == true) {
      return Failure('Target file already exists', 
          exception: FileAlreadyExistsException(targetPath));
    }
    
    return await _repository.moveFile(sourcePath, targetPath);
  }
  
  Future<Result<void>> renameFile(String oldPath, String newName) async {
    // During migration period, allow renames but warn about non-app directories
    if (!await _appDirs.isPathAllowed(oldPath)) {
      debugPrint('Warning: Renaming file outside app directories: $oldPath');
    }
    
    final parentDir = path.dirname(oldPath);
    final newPath = path.join(parentDir, newName);
    
    if (oldPath == newPath) {
      return const Success(null);
    }
    
    final targetExistsResult = await _repository.exists(newPath);
    if (targetExistsResult.data == true) {
      return Failure('Target file already exists', 
          exception: FileAlreadyExistsException(newPath));
    }
    
    return await _repository.moveFile(oldPath, newPath);
  }
  
  String _generateMainTexContent(String projectName) {
    return '''\\documentclass{article}
\\title{$projectName}
\\author{User}
\\date{\\today}

\\begin{document}
\\maketitle

Hello, this is a new LaTeX document!

\\end{document}
''';
  }
  
  String _generateFileContent(String documentName, String fileType) {
    switch (fileType) {
      case 'tex':
        return '''\\documentclass{article}
\\title{$documentName}
\\author{User}
\\date{\\today}

\\begin{document}
\\maketitle

This is a new document in your LaTeX project.

\\end{document}
''';
      case 'md':
        return '# $documentName\n\nThis is a new markdown file.';
      case 'txt':
        return 'This is a new text file.';
      default:
        return '';
    }
  }
}