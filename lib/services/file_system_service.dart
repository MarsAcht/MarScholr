import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../theme/app_theme.dart';

/// Custom exception for path access issues
class PathAccessException implements Exception {
  final String message;
  
  PathAccessException(this.message);
  
  @override
  String toString() => message;
}

/// Enum representing possible outcomes when moving a file
enum MoveFileResult {
  success,
  fileNotExists,
  targetFileAlreadyExists,
  error
}

/// Result class for move operation
class MoveFileResponse {
  final MoveFileResult result;
  final String? message;
  final String? fileName;
  final String? targetDirName;

  MoveFileResponse({
    required this.result,
    this.message,
    this.fileName,
    this.targetDirName,
  });

  bool get isSuccess => result == MoveFileResult.success;
}

/// Enum representing possible errors when renaming
enum RenameErrorType {
  sourceNotExists,
  targetExists,
  copyFailed,
  unknown
}

/// Result class for rename operations
class RenameResponse {
  final bool success;
  final String message;
  final RenameErrorType? errorType;
  final String? newPath;
  final bool warning;

  RenameResponse({
    required this.success,
    required this.message,
    this.errorType,
    this.newPath,
    this.warning = false,
  });
}

class FileSystemService {
  // 单例模式
  static final FileSystemService _instance = FileSystemService._internal();
  factory FileSystemService() => _instance;
  FileSystemService._internal();

  // Define supported file extensions as a constant for better performance
  static const List<String> supportedFileExtensions = [
    '.tex', '.txt', '.md', '.json', '.yaml', '.css', '.html', '.js'
  ];

  // 本地文件系统实例
  final _fs = const LocalFileSystem();
  
  // 用户选择的项目根目录
  String? _projectsRootPath;
  
  // 获取项目根目录
  Future<String?> getProjectsRootPath() async {
    if (_projectsRootPath != null) {
      return _projectsRootPath;
    }
    
    final prefs = await SharedPreferences.getInstance();
    _projectsRootPath = prefs.getString('projects_root_path');
    return _projectsRootPath;
  }
  
  // 设置项目根目录
  Future<void> setProjectsRootPath(String path) async {
    _projectsRootPath = path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('projects_root_path', path);
  }
  
  // 检查路径是否存在并具有访问权限
  Future<bool> pathExists(String path) async {
    try {
      final dir = _fs.directory(path);
      // First check if exists
      if (!await dir.exists()) {
        return false;
      }
      
      // Then verify we have read permission by trying to list contents
      await dir.list().first;
      return true;
    } catch (e) {
      // If we get here, directory exists but we don't have permission
      print("Path exists but access denied: $e");
      return false;
    }
  }
  
  // 获取所有项目
  Future<List<Project>> getProjects() async {
    final rootPath = await getProjectsRootPath();
    print('FileSystemService - getProjects: Root path is $rootPath');
    if (rootPath == null) {
      print('FileSystemService - getProjects: Root path is null, returning empty list');
      return [];
    }
    
    try {
      final rootDir = _fs.directory(rootPath);
      final exists = await rootDir.exists();
      print('FileSystemService - getProjects: Directory exists: $exists');
      if (!exists) {
        print('FileSystemService - getProjects: Directory does not exist, returning empty list');
        return [];
      }
      
      // Test access permissions by trying to list contents
      try {
        await rootDir.list().first;
      } catch (e) {
        // Permission denied, return empty list instead of throwing error
        print("Permission denied to access directory: $e");
        return [];
      }
      
      final List<Project> projects = [];
      final entities = await rootDir.list().toList();
      
      // 筛选出目录（每个目录作为一个项目）
      final dirs = entities.whereType<Directory>().toList();
      
      for (var dir in dirs) {
        final dirName = path.basename(dir.path);
        
        try {
          // 检查目录中的文件
          final files = await dir.list().where((entity) => 
            entity is File && entity.path.toLowerCase().endsWith('.tex')
          ).toList();
          
          // 如果目录中有.tex文件，则视为有效项目
          if (files.isNotEmpty) {
            final projectInfo = await _getProjectInfo(dir.path);
            final lastModified = await _getLatestModificationDate(dir.path);
            
            final documents = await _getProjectDocuments(dir.path);
            
            projects.add(Project(
              id: dir.path,
              title: projectInfo['title'] ?? dirName,
              createdAt: projectInfo['createdAt'] ?? lastModified,
              lastModified: lastModified,
              documents: documents,
              mainDocument: files.isNotEmpty ? files.first.path : null,
            ));
          }
        } catch (e) {
          print("Error accessing project directory $dirName: $e");
          // Continue with next directory
          continue;
        }
      }
      
      return projects;
    } catch (e) {
      // If we get any error, simply return empty list
      print("Error listing projects: $e");
      return [];
    }
  }
  
  // 获取项目信息（使用目录名作为项目名称）
  Future<Map<String, dynamic>> _getProjectInfo(String projectPath) async {
    // 使用目录名作为项目名称
    final dirName = path.basename(projectPath);
    return {
      'title': dirName
    };
  }
  
  // 获取目录中最新修改日期
  Future<DateTime> _getLatestModificationDate(String dirPath) async {
    DateTime latestDate = DateTime(1970);
    
    final dir = _fs.directory(dirPath);
    final entities = await dir.list(recursive: true).toList();
    
    for (var entity in entities) {
      if (entity is File) {
        final stat = await entity.stat();
        if (stat.modified.isAfter(latestDate)) {
          latestDate = stat.modified;
        }
      }
    }
    
    return latestDate.isAfter(DateTime(1980)) ? latestDate : DateTime.now();
  }
  
  // 获取项目中的所有文档
  Future<List<Document>> _getProjectDocuments(String projectPath) async {
    final List<Document> documents = [];
    final dir = _fs.directory(projectPath);
    
    try {
      // Define a list of supported file extensions
      final supportedExtensions = ['.tex', '.txt', '.md', '.json', '.yaml', '.css', '.html', '.js'];
      
      // Get all supported files
      final allSupportedFiles = await dir.list(recursive: true)
        .where((entity) => entity is File && 
                         supportedExtensions.contains(path.extension(entity.path).toLowerCase()))
        .cast<File>()
        .toList();
      
      // Separate TeX files for special handling
      final allTexFiles = allSupportedFiles
        .where((file) => path.extension(file.path).toLowerCase() == '.tex')
        .toList();
      
      // Get non-TeX files
      final nonTexFiles = allSupportedFiles
        .where((file) => path.extension(file.path).toLowerCase() != '.tex')
        .toList();
      
      // Find files that are likely main document files
      final mainDocumentFiles = <File>[];
      final regularFiles = <File>[];
      
      // Process TeX files
      for (final file in allTexFiles) {
        final fileName = path.basename(file.path);
        final content = await file.readAsString();
        
        // Check if this is a main document by looking for documentclass
        if (fileName.toLowerCase() == 'main.tex' || 
            content.contains('\\documentclass') ||
            content.contains('\\begin{document}')) {
          mainDocumentFiles.add(file);
        } else {
          regularFiles.add(file);
        }
      }
      
      // If no main documents found but we have tex files, treat them all as separate documents
      if (mainDocumentFiles.isEmpty && regularFiles.isNotEmpty) {
        mainDocumentFiles.addAll(regularFiles);
        regularFiles.clear();
      }
      
      // Process TeX files first
      for (int i = 0; i < mainDocumentFiles.length; i++) {
        final mainFile = mainDocumentFiles[i];
        final mainFilePath = mainFile.path;
        final mainFileName = path.basename(mainFilePath);
        final mainFileDir = path.dirname(mainFilePath);
        final documentTitle = _getDocumentTitle(mainFilePath, projectPath);
        
        // Find related files that might be part of this document
        // (files in the same directory or subdirectories)
        final relatedFiles = <File>[mainFile];
        
        for (final file in regularFiles) {
          final fileDir = path.dirname(file.path);
          
          // Check if this file is in the same directory or a subdirectory
          if (fileDir == mainFileDir || fileDir.startsWith(mainFileDir)) {
            relatedFiles.add(file);
          }
        }
        
        final lastModified = await _getLatestModificationDate(mainFileDir);
        
        documents.add(Document(
          id: mainFilePath,
          title: documentTitle,
          createdAt: lastModified,
          lastModified: lastModified,
          file: GeneralFile(
            content: await mainFile.readAsString(),
            fileType: path.extension(mainFileName).replaceFirst('.', ''),
          ),
          filename: mainFileName,
        ));
      }
      
      // Process non-TeX files
      for (final file in nonTexFiles) {
        final filePath = file.path;
        final fileName = path.basename(filePath);
        // No need to store fileDir since we're not using it
        final documentTitle = _getDocumentTitle(filePath, projectPath);
        final fileExtension = path.extension(fileName).replaceFirst('.', '');
        
        final stat = await file.stat();
        
        documents.add(Document(
          id: filePath,
          title: documentTitle,
          createdAt: stat.changed,
          lastModified: stat.modified,
          file: GeneralFile(
            content: await file.readAsString(),
            fileType: fileExtension,
          ),
          filename: fileName,
        ));
      }
      
    } catch (e) {
      print('Error getting project documents: $e');
    }
    
    return documents;
  }
  
  // Helper method to get a document title from its path
  String _getDocumentTitle(String filePath, String projectPath) {
    final relativePath = path.relative(filePath, from: projectPath);
    final fileName = path.basenameWithoutExtension(filePath);
    
    // If the file is directly in the project root, use the filename
    if (path.dirname(relativePath) == '.') {
      return fileName;
    }
    
    // Otherwise, use the parent directory name + filename
    final dirName = path.basename(path.dirname(filePath));
    return '$dirName/$fileName';
  }
  
  // 读取文件内容
  Future<String> readFile(String filePath) async {
    try {
      final file = _fs.file(filePath);
      if (await file.exists()) {
        return await file.readAsString();
      }
    } catch (e) {
      print('Error reading file: $e');
    }
    return '';
  }
  
  // 写入文件内容
  Future<bool> writeFile(String filePath, String content) async {
    try {
      final file = _fs.file(filePath);
      await file.writeAsString(content);
      return true;
    } catch (e) {
      print('Error writing file: $e');
      return false;
    }
  }
  
  // 创建新项目
  Future<Project?> createProject(String projectName, String rootPath) async {
    try {
      final projectPath = path.join(rootPath, projectName);
      final dir = _fs.directory(projectPath);
      
      if (await dir.exists()) {
        // 项目已存在
        return null;
      }
      
      // 创建项目目录
      await dir.create();
      
      // 创建主文件
      final mainFile = _fs.file(path.join(projectPath, 'main.tex'));
      await mainFile.writeAsString('''\\documentclass{article}
\\title{$projectName}
\\author{User}
\\date{\\today}

\\begin{document}
\\maketitle

Hello, this is a new LaTeX document!

\\end{document}
''');

      final now = DateTime.now();

      // 返回新项目
      return Project(
        id: projectPath,
        title: projectName,
        createdAt: now,
        lastModified: now,
        documents: [
          Document(
            id: projectPath,
            title: projectName,
            createdAt: now,
            lastModified: now,
  
            file: GeneralFile(
              content: await mainFile.readAsString(),
              fileType: 'tex',
            ),
            filename: 'main.tex',
          )
        ],
        mainDocument: 'main.tex',
      );
    } catch (e) {
      print('Error creating project: $e');
      return null;
    }
  }
  
  // 创建新文档
  Future<Document?> createDocument(String projectPath, String documentName) async {
    try {
      final documentFilePath = path.join(projectPath, '$documentName.tex');
      final file = _fs.file(documentFilePath);
      
      if (await file.exists()) {
        // 文件已存在
        return null;
      }
      
      // 创建文件
      final now = DateTime.now();
      await file.writeAsString('''\\documentclass{article}
\\title{$documentName}
\\author{User}
\\date{\\today}

\\begin{document}
\\maketitle

This is a new document in your LaTeX project.

\\end{document}
''');

      // 返回新文档
      return Document(
        id: documentFilePath,
        title: documentName,
        createdAt: now,
        lastModified: now,
        file: GeneralFile(
          content: await file.readAsString(),
          fileType: 'tex',
        ),
        filename: '$documentName.tex',
      );
    } catch (e) {
      print('Error creating document: $e');
      return null;
    }
  }

  // Method to get a project by ID
  Future<Project?> getProjectById(String projectPath) async {
    try {
      if (!await pathExists(projectPath)) {
        return null;
      }
      
      final dir = _fs.directory(projectPath);
      final lastModified = await _getLatestModificationDate(projectPath);
      final projectInfo = await _getProjectInfo(projectPath);
      final documents = await _getProjectDocuments(projectPath);
      
      // Define a list of supported file extensions
      final supportedExtensions = ['.tex', '.txt', '.md', '.json', '.yaml', '.css', '.html', '.js'];
      
      // Find all supported files
      final files = await dir.list()
        .where((entity) => entity is File && 
                         supportedExtensions.contains(path.extension(entity.path).toLowerCase()))
        .map((entity) => entity.path)
        .toList();
      
      // Prioritize .tex files for main document
      final texFiles = files.where((file) => file.toLowerCase().endsWith('.tex')).toList();
      String? mainDocument = texFiles.isNotEmpty ? texFiles.first : (files.isNotEmpty ? files.first : null);
      
      return Project(
        id: projectPath,
        title: projectInfo['title'] ?? path.basename(projectPath),
        createdAt: projectInfo['createdAt'] ?? lastModified,
        lastModified: lastModified,
        documents: documents,
        mainDocument: mainDocument ?? '',
      );
    } catch (e) {
      print("Error getting project: $e");
      return null;
    }
  }

  // Create a directory
  Future<bool> createDirectory(String dirPath) async {
    try {
      final dir = _fs.directory(dirPath);
      await dir.create(recursive: true);
      return true;
    } catch (e) {
      print("Error creating directory: $e");
      return false;
    }
  }
  
  // Delete a directory
  Future<bool> deleteDirectory(String dirPath) async {
    try {
      final dir = _fs.directory(dirPath);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
        return true;
      }
      return false;
    } catch (e) {
      print("Error deleting directory: $e");
      return false;
    }
  }

  // Delete a file
  Future<bool> deleteFile(String filePath) async {
    try {
      final file = _fs.file(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print("Error deleting file: $e");
      return false;
    }
  }

  /// Move a file from one directory to another
  /// 
  /// Returns a [MoveFileResponse] with details about the success or failure of the operation
  Future<MoveFileResponse> moveFile({
    required String sourcePath, 
    required String targetDirPath,
    bool overwrite = false,
  }) async {
    // Normalize paths to ensure consistent handling
    final normalizedSourcePath = path.normalize(sourcePath);
    final normalizedTargetDirPath = path.normalize(targetDirPath);
    
    final fileName = path.basename(normalizedSourcePath);
    final targetPath = path.join(normalizedTargetDirPath, fileName);
    
    // Log the operation for debugging
    print('Moving file: "$normalizedSourcePath" to "$targetPath"');
    
    // Don't move if source and target are the same
    if (normalizedSourcePath == targetPath) {
      return MoveFileResponse(
        result: MoveFileResult.success,
        message: 'File is already in the target directory',
        fileName: fileName,
        targetDirName: path.basename(normalizedTargetDirPath),
      );
    }
    
    try {
      // Create a file object for the source
      final sourceFile = _fs.file(normalizedSourcePath);
      
      // Check if source file exists
      if (!await sourceFile.exists()) {
        print('Source file does not exist: $normalizedSourcePath');
        return MoveFileResponse(
          result: MoveFileResult.fileNotExists,
          message: 'File "$fileName" does not exist',
          fileName: fileName,
        );
      }
      
      // Ensure target directory exists
      final targetDirObj = _fs.directory(normalizedTargetDirPath);
      if (!await targetDirObj.exists()) {
        print('Creating target directory: $normalizedTargetDirPath');
        await targetDirObj.create(recursive: true);
      }
      
      // Check if the target file already exists and we're not overwriting
      final targetFile = _fs.file(targetPath);
      if (!overwrite && await targetFile.exists()) {
        return MoveFileResponse(
          result: MoveFileResult.targetFileAlreadyExists,
          message: 'A file named "$fileName" already exists in the destination folder',
          fileName: fileName,
          targetDirName: path.basename(normalizedTargetDirPath),
        );
      }
      
      // Read the file content
      final content = await sourceFile.readAsString();
      
      // Write content to the new location
      await targetFile.writeAsString(content);
      print('Wrote content to new location: $targetPath');
      
      // Delete the original file
      await sourceFile.delete();
      print('Deleted original file: $normalizedSourcePath');
      
      return MoveFileResponse(
        result: MoveFileResult.success,
        message: 'Moved "$fileName" to ${path.basename(normalizedTargetDirPath)}',
        fileName: fileName,
        targetDirName: path.basename(normalizedTargetDirPath),
      );
    } catch (e) {
      print('Error moving file: $e');
      return MoveFileResponse(
        result: MoveFileResult.error,
        message: 'Error moving file: $e',
        fileName: fileName,
      );
    }
  }

  /// Move a folder and all its contents to another location
  Future<MoveFileResponse> moveFolder({
    required String sourceFolderPath,
    required String targetParentPath,
    bool overwrite = false,
  }) async {
    final folderName = path.basename(sourceFolderPath);
    final targetPath = path.join(targetParentPath, folderName);
    
    // Don't move if source and target are the same
    if (sourceFolderPath == targetPath) {
      return MoveFileResponse(
        result: MoveFileResult.success,
        message: 'Folder is already in the target directory',
        fileName: folderName,
        targetDirName: path.basename(targetParentPath),
      );
    }
    
    try {
      // Create directory objects
      final sourceDir = _fs.directory(sourceFolderPath);
      final targetDir = _fs.directory(targetPath);
      
      // Check if source directory exists
      if (!await sourceDir.exists()) {
        return MoveFileResponse(
          result: MoveFileResult.fileNotExists,
          message: 'Folder "$folderName" does not exist',
          fileName: folderName,
        );
      }
      
      // Check if target directory already exists and we're not overwriting
      if (!overwrite && await targetDir.exists()) {
        return MoveFileResponse(
          result: MoveFileResult.targetFileAlreadyExists,
          message: 'A folder named "$folderName" already exists in the destination folder',
          fileName: folderName,
          targetDirName: path.basename(targetParentPath),
        );
      }
      
      // Ensure parent directory exists
      final targetParentDir = _fs.directory(targetParentPath);
      if (!await targetParentDir.exists()) {
        await targetParentDir.create(recursive: true);
      }
      
      // Create the target directory
      if (!await targetDir.exists()) {
        await targetDir.create();
      }
      
      // Copy all files recursively
      await _copyDirectory(sourceFolderPath, targetPath);
      
      // Delete the original directory
      await sourceDir.delete(recursive: true);
      
      return MoveFileResponse(
        result: MoveFileResult.success,
        message: 'Moved folder "$folderName" to ${path.basename(targetParentPath)}',
        fileName: folderName,
        targetDirName: path.basename(targetParentPath),
      );
    } catch (e) {
      return MoveFileResponse(
        result: MoveFileResult.error,
        message: 'Error moving folder: $e',
        fileName: folderName,
      );
    }
  }

  // Helper to copy directory contents
  Future<void> _copyDirectory(String sourcePath, String targetPath) async {
    final sourceDir = _fs.directory(sourcePath);
    final targetDir = _fs.directory(targetPath);
    
    await targetDir.create(recursive: true);
    
    await for (final entity in sourceDir.list(recursive: false)) {
      final newPath = path.join(targetPath, path.basename(entity.path));
      
      if (entity is File) {
        await entity.copy(newPath);
      } else if (entity is Directory) {
        await _copyDirectory(entity.path, newPath);
      }
    }
  }

  /// Copy a directory and all its contents to another location
  Future<bool> copyDirectory(String sourcePath, String targetPath) async {
    try {
      final sourceDir = _fs.directory(sourcePath);
      final targetDir = _fs.directory(targetPath);
      
      // Check if source directory exists
      if (!await sourceDir.exists()) {
        return false;
      }
      
      // Create the target directory if it doesn't exist
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }
      
      try {
        await for (var entity in sourceDir.list()) {
          final String entityBasename = path.basename(entity.path);
          final String newEntityPath = path.join(targetPath, entityBasename);
          
          if (entity is File) {
            try {
              // Try the faster copy method first
              await entity.copy(newEntityPath);
            } catch (e) {
              // Fall back to read/write if copy fails
              final content = await entity.readAsString();
              await _fs.file(newEntityPath).writeAsString(content);
            }
          } else if (entity is Directory) {
            await copyDirectory(entity.path, newEntityPath);
          }
        }
        return true;
      } catch (e) {
        print('Error copying directory contents: $e');
        return false;
      }
    } catch (e) {
      print('Error in copyDirectory: $e');
      return false;
    }
  }

  /// Rename a file
  Future<RenameResponse> renameFile({
    required String oldPath, 
    required String newName,
    bool overwrite = false
  }) async {
    try {
      final parentDir = path.dirname(oldPath);
      final newPath = path.join(parentDir, newName);
      
      // Check if the source file exists
      final oldFile = _fs.file(oldPath);
      if (!await oldFile.exists()) {
        return RenameResponse(
          success: false,
          message: 'Source file does not exist',
          errorType: RenameErrorType.sourceNotExists
        );
      }
      
      // Check if target already exists and we're not overwriting
      final newFile = _fs.file(newPath);
      if (!overwrite && await newFile.exists()) {
        return RenameResponse(
          success: false,
          message: 'A file with this name already exists',
          errorType: RenameErrorType.targetExists,
          newPath: newPath
        );
      }
      
      try {
        // Try the faster copy-and-delete approach first
        await oldFile.rename(newPath);
      } catch (e) {
        print('File copy failed, falling back to read/write: $e');
        // Fall back to read/write approach
        final content = await readFile(oldPath);
        await writeFile(newPath, content);
        await oldFile.delete();
      }
      
      return RenameResponse(
        success: true,
        message: 'File renamed successfully',
        newPath: newPath
      );
    } catch (e) {
      print('Error renaming file: $e');
      return RenameResponse(
        success: false,
        message: 'Error renaming file: $e',
        errorType: RenameErrorType.unknown
      );
    }
  }
  
  /// Rename a folder
  Future<RenameResponse> renameFolder({
    required String oldPath, 
    required String newName,
    bool overwrite = false
  }) async {
    try {
      final parentDir = path.dirname(oldPath);
      final newPath = path.join(parentDir, newName);
      
      // Check if source directory exists
      final oldDir = _fs.directory(oldPath);
      if (!await oldDir.exists()) {
        return RenameResponse(
          success: false,
          message: 'Source directory does not exist',
          errorType: RenameErrorType.sourceNotExists
        );
      }
      
      // Check if target already exists and we're not overwriting
      final newDir = _fs.directory(newPath);
      if (!overwrite && await newDir.exists()) {
        return RenameResponse(
          success: false,
          message: 'A folder with this name already exists',
          errorType: RenameErrorType.targetExists,
          newPath: newPath
        );
      }
      
      // Create the new directory
      await newDir.create();
      
      // Copy all contents from old directory to new directory
      final copySuccess = await copyDirectory(oldPath, newPath);
      if (!copySuccess) {
        // Clean up if copy failed
        if (await newDir.exists()) {
          await newDir.delete(recursive: true);
        }
        return RenameResponse(
          success: false,
          message: 'Failed to copy directory contents',
          errorType: RenameErrorType.copyFailed
        );
      }
      
      try {
        // Try to delete the old directory and its contents
        await oldDir.delete(recursive: true);
      } catch (e) {
        print('Warning: Could not delete old directory: $e');
        return RenameResponse(
          success: true,
          message: 'Folder renamed but could not remove the original folder. You may have duplicates.',
          warning: true,
          newPath: newPath
        );
      }
      
      return RenameResponse(
        success: true,
        message: 'Folder renamed successfully',
        newPath: newPath
      );
    } catch (e) {
      print('Error renaming folder: $e');
      return RenameResponse(
        success: false,
        message: 'Error renaming folder: $e',
        errorType: RenameErrorType.unknown
      );
    }
  }

  /// Check if a file or directory exists at the given path
  Future<bool> exists(String filePath) async {
    try {
      return await _fs.type(filePath) != FileSystemEntityType.notFound;
    } catch (e) {
      print('Error checking if path exists: $e');
      return false;
    }
  }

  Future<Document> _createDocumentFromFile(File mainFile, String projectPath) async {
    final mainFilePath = mainFile.path;
    final mainFileName = path.basename(mainFilePath);
    final mainFileDir = path.dirname(mainFilePath);
    final documentTitle = _getDocumentTitle(mainFilePath, projectPath);
    final lastModified = await _getLatestModificationDate(mainFileDir);

    return Document(
      id: mainFilePath,
      title: documentTitle,
      createdAt: lastModified,
      lastModified: lastModified,
      file: GeneralFile(
        content: await mainFile.readAsString(),
        fileType: path.extension(mainFileName).replaceFirst('.', ''),
      ),
      filename: mainFileName,
    );
  }
} 