import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '../../core/result/result.dart';

/// Service for managing app-scoped directories on different platforms
class AppDirectoriesService {
  static final AppDirectoriesService _instance = AppDirectoriesService._internal();
  factory AppDirectoriesService() => _instance;
  AppDirectoriesService._internal();

  String? _documentsPath;
  String? _projectsPath;

  /// Get the app's documents directory where projects will be stored
  Future<Result<String>> getDocumentsDirectory() async {
    if (_documentsPath != null) {
      return Success(_documentsPath!);
    }

    try {
      Directory? directory;
      
      if (Platform.isIOS || Platform.isMacOS) {
        // On iOS/macOS, use application documents directory
        directory = await getApplicationDocumentsDirectory();
      } else if (Platform.isAndroid) {
        // On Android, use external storage directory (if available) or application documents
        try {
          directory = await getExternalStorageDirectory();
          directory ??= await getApplicationDocumentsDirectory();
        } catch (e) {
          directory = await getApplicationDocumentsDirectory();
        }
      } else {
        // For other platforms (Windows, Linux), use application documents
        directory = await getApplicationDocumentsDirectory();
      }

      _documentsPath = directory.path;
      return Success(_documentsPath!);
    } catch (e) {
      return Failure('Failed to get documents directory: $e');
    }
  }

  /// Get the projects root directory within the app's documents directory
  Future<Result<String>> getProjectsDirectory() async {
    if (_projectsPath != null) {
      return Success(_projectsPath!);
    }

    final documentsResult = await getDocumentsDirectory();
    if (documentsResult.isFailure) {
      return Failure(documentsResult.error!);
    }

    try {
      _projectsPath = path.join(documentsResult.data!, 'LaTeX_Projects');
      final projectsDir = Directory(_projectsPath!);
      
      // Create the projects directory if it doesn't exist
      if (!await projectsDir.exists()) {
        await projectsDir.create(recursive: true);
      }

      return Success(_projectsPath!);
    } catch (e) {
      return Failure('Failed to create projects directory: $e');
    }
  }

  /// Get a project-specific directory path
  Future<Result<String>> getProjectPath(String projectName) async {
    final projectsResult = await getProjectsDirectory();
    if (projectsResult.isFailure) {
      return Failure(projectsResult.error!);
    }

    final projectPath = path.join(projectsResult.data!, projectName);
    return Success(projectPath);
  }

  /// Get the temporary directory for compilation work
  Future<Result<String>> getTempDirectory() async {
    try {
      final directory = await getTemporaryDirectory();
      final tempPath = path.join(directory.path, 'latex_compilation');
      
      final tempDir = Directory(tempPath);
      if (!await tempDir.exists()) {
        await tempDir.create(recursive: true);
      }

      return Success(tempPath);
    } catch (e) {
      return Failure('Failed to get temp directory: $e');
    }
  }

  /// Check if a path is within the app's allowed directories
  Future<bool> isPathAllowed(String filePath) async {
    try {
      final documentsResult = await getDocumentsDirectory();
      if (documentsResult.isFailure) {
        return false;
      }

      final docsPath = documentsResult.data!;
      final normalizedPath = path.normalize(filePath);
      final normalizedDocsPath = path.normalize(docsPath);

      return normalizedPath.startsWith(normalizedDocsPath);
    } catch (e) {
      // If there's any error checking paths, be permissive for now
      return true;
    }
  }

  /// Convert an absolute path to a relative path within the app directory
  Future<Result<String>> getRelativePath(String absolutePath) async {
    final documentsResult = await getDocumentsDirectory();
    if (documentsResult.isFailure) {
      return Failure(documentsResult.error!);
    }

    try {
      final relativePath = path.relative(absolutePath, from: documentsResult.data!);
      return Success(relativePath);
    } catch (e) {
      return Failure('Failed to get relative path: $e');
    }
  }

  /// Convert a relative path to an absolute path within the app directory
  Future<Result<String>> getAbsolutePath(String relativePath) async {
    final documentsResult = await getDocumentsDirectory();
    if (documentsResult.isFailure) {
      return Failure(documentsResult.error!);
    }

    try {
      final absolutePath = path.join(documentsResult.data!, relativePath);
      return Success(absolutePath);
    } catch (e) {
      return Failure('Failed to get absolute path: $e');
    }
  }

  /// Clear cached paths (useful for testing or when app directories change)
  void clearCache() {
    _documentsPath = null;
    _projectsPath = null;
  }
}