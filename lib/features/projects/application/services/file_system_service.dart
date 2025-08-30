import 'package:path/path.dart' as path;
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/data/repositories/file_system_repository.dart';
import 'package:app/features/projects/application/services/file_operations_service.dart';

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

/// Legacy compatibility layer for the old FileSystemService API
/// This maintains backward compatibility while delegating to the new architecture
class FileSystemService {
  static final FileSystemService _instance = FileSystemService._internal();
  factory FileSystemService() => _instance;
  FileSystemService._internal() {
    _repository = LocalFileSystemRepository();
    _fileService = FileOperationsService(_repository);
  }

  late final FileSystemRepository _repository;
  late final FileOperationsService _fileService;

  static const List<String> supportedFileExtensions = 
      FileOperationsService.supportedFileExtensions;
  
  Future<String?> getProjectsRootPath() async {
    final result = await _fileService.getProjectsRootPath();
    return result.data;
  }
  
  Future<void> setProjectsRootPath(String projectPath) async {
    await _fileService.setProjectsRootPath(projectPath);
  }
  
  Future<bool> pathExists(String filePath) async {
    final result = await _fileService.validatePath(filePath);
    return result.isSuccess && result.data == true;
  }
  
  Future<List<Project>> getProjects() async {
    final result = await _fileService.getProjects();
    return result.data ?? [];
  }
  
  Future<String> readFile(String filePath) async {
    final result = await _repository.readFile(filePath);
    return result.data ?? '';
  }
  
  Future<bool> writeFile(String filePath, String content) async {
    final result = await _repository.writeFile(filePath, content);
    return result.isSuccess;
  }
  
  Future<Project?> createProject(String projectName, String rootPath) async {
    final result = await _fileService.createProject(projectName, rootPath);
    return result.data;
  }
  
  Future<Document?> createDocument(String projectPath, String documentName) async {
    final result = await _fileService.createDocument(projectPath, documentName);
    return result.data;
  }
  
  Future<Project?> getProjectById(String projectPath) async {
    final projectsResult = await getProjects();
    for (final project in projectsResult) {
      if (project.id == projectPath) {
        return project;
      }
    }
    return null;
  }
  
  Future<bool> createDirectory(String dirPath) async {
    final result = await _repository.createDirectory(dirPath);
    return result.isSuccess;
  }
  
  Future<bool> deleteDirectory(String dirPath) async {
    final result = await _repository.deleteDirectory(dirPath);
    return result.isSuccess;
  }
  
  Future<bool> deleteFile(String filePath) async {
    final result = await _repository.deleteFile(filePath);
    return result.isSuccess;
  }
  
  Future<bool> exists(String filePath) async {
    final result = await _repository.exists(filePath);
    return result.data ?? false;
  }
  
  // Legacy move and rename methods for backward compatibility
  Future<MoveFileResponse> moveFile({
    required String sourcePath, 
    required String targetDirPath,
    bool overwrite = false,
  }) async {
    final fileName = path.basename(sourcePath);
    final result = await _fileService.moveFile(sourcePath, targetDirPath);
    
    if (result.isSuccess) {
      return MoveFileResponse(
        result: MoveFileResult.success,
        message: 'Moved "$fileName" successfully',
        fileName: fileName,
        targetDirName: path.basename(targetDirPath),
      );
    } else {
      final errorMessage = result.error ?? 'Unknown error';
      if (errorMessage.contains('already exists')) {
        return MoveFileResponse(
          result: MoveFileResult.targetFileAlreadyExists,
          message: errorMessage,
          fileName: fileName,
        );
      } else if (errorMessage.contains('not found')) {
        return MoveFileResponse(
          result: MoveFileResult.fileNotExists,
          message: errorMessage,
          fileName: fileName,
        );
      } else {
        return MoveFileResponse(
          result: MoveFileResult.error,
          message: errorMessage,
          fileName: fileName,
        );
      }
    }
  }
  
  Future<MoveFileResponse> moveFolder({
    required String sourceFolderPath,
    required String targetParentPath,
    bool overwrite = false,
  }) async {
    final folderName = path.basename(sourceFolderPath);
    final targetPath = path.join(targetParentPath, folderName);
    
    final result = await _repository.moveFile(sourceFolderPath, targetPath);
    
    if (result.isSuccess) {
      return MoveFileResponse(
        result: MoveFileResult.success,
        message: 'Moved folder "$folderName" successfully',
        fileName: folderName,
        targetDirName: path.basename(targetParentPath),
      );
    } else {
      return MoveFileResponse(
        result: MoveFileResult.error,
        message: result.error ?? 'Unknown error',
        fileName: folderName,
      );
    }
  }
  
  Future<RenameResponse> renameFile({
    required String oldPath, 
    required String newName,
    bool overwrite = false
  }) async {
    final result = await _fileService.renameFile(oldPath, newName);
    
    if (result.isSuccess) {
      return RenameResponse(
        success: true,
        message: 'File renamed successfully',
        newPath: path.join(path.dirname(oldPath), newName),
      );
    } else {
      final errorMessage = result.error ?? 'Unknown error';
      RenameErrorType? errorType;
      
      if (errorMessage.contains('not found')) {
        errorType = RenameErrorType.sourceNotExists;
      } else if (errorMessage.contains('already exists')) {
        errorType = RenameErrorType.targetExists;
      } else {
        errorType = RenameErrorType.unknown;
      }
      
      return RenameResponse(
        success: false,
        message: errorMessage,
        errorType: errorType,
      );
    }
  }
  
  Future<RenameResponse> renameFolder({
    required String oldPath, 
    required String newName,
    bool overwrite = false
  }) async {
    final newPath = path.join(path.dirname(oldPath), newName);
    final result = await _repository.moveFile(oldPath, newPath);
    
    if (result.isSuccess) {
      return RenameResponse(
        success: true,
        message: 'Folder renamed successfully',
        newPath: newPath,
      );
    } else {
      return RenameResponse(
        success: false,
        message: result.error ?? 'Unknown error',
        errorType: RenameErrorType.unknown,
      );
    }
  }
  
  Future<bool> copyDirectory(String sourcePath, String targetPath) async {
    final result = await _repository.copyFile(sourcePath, targetPath);
    return result.isSuccess;
  }
}
