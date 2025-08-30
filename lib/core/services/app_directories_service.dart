import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:app/core/result/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for managing app-scoped directories on different platforms
class AppDirectoriesService {
  static final AppDirectoriesService _instance = AppDirectoriesService._internal();
  factory AppDirectoriesService() => _instance;
  AppDirectoriesService._internal();

  String? _documentsPath;
  String? _projectsPath;
  String? _customProjectsPath; // persisted custom root (outside app docs)
  static const String _customRootKey = 'custom_projects_root_path';

  /// Get the app's documents directory where projects will be stored
  Future<Result<String>> getDocumentsDirectory() async {
    if (_documentsPath != null) {
      return Success(_documentsPath!);
    }

    try {
      Directory? directory;
      
      if (Platform.isIOS || Platform.isMacOS) {
        directory = await getApplicationDocumentsDirectory();
      } else if (Platform.isAndroid) {
        try {
          directory = await getExternalStorageDirectory();
          directory ??= await getApplicationDocumentsDirectory();
        } catch (e) {
          directory = await getApplicationDocumentsDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      _documentsPath = directory.path;
      return Success(_documentsPath!);
    } catch (e) {
      return Failure('Failed to get documents directory: $e');
    }
  }

  /// Get the projects root directory.
  /// If a custom directory was selected, use it (if it still exists), otherwise
  /// fall back to the default path under the app documents directory.
  Future<Result<String>> getProjectsDirectory() async {
    // Prefer cached value if already resolved
    if (_projectsPath != null) {
      return Success(_projectsPath!);
    }

    // Load custom path from preferences if not cached
    if (_customProjectsPath == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        _customProjectsPath = prefs.getString(_customRootKey);
      } catch (_) {}
    }

    // If there is a custom path and it exists, use it
    if (_customProjectsPath != null) {
      final customDir = Directory(_customProjectsPath!);
      if (await customDir.exists()) {
        _projectsPath = _customProjectsPath;
        return Success(_projectsPath!);
      }
    }

    // Fallback to default managed directory under app docs
    final documentsResult = await getDocumentsDirectory();
    if (documentsResult.isFailure) {
      return Failure(documentsResult.error!);
    }
    try {
      final fallback = path.join(documentsResult.data!, 'LaTeX_Projects');
      final projectsDir = Directory(fallback);
      if (!await projectsDir.exists()) {
        await projectsDir.create(recursive: true);
      }
      _projectsPath = fallback;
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

  /// Check if a path is within allowed directories
  Future<bool> isPathAllowed(String filePath) async {
    try {
      final documentsResult = await getDocumentsDirectory();
      if (documentsResult.isFailure) {
        return false;
      }

      final docsPath = documentsResult.data!;
      final normalizedPath = path.normalize(filePath);
      final normalizedDocsPath = path.normalize(docsPath);
      // If custom projects root is set, allow within that root too
      String? customRoot = _customProjectsPath;
      if (customRoot == null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          customRoot = prefs.getString(_customRootKey);
          _customProjectsPath = customRoot;
        } catch (_) {}
      }
      final normalizedCustom = customRoot != null ? path.normalize(customRoot) : null;
      final inDocs = normalizedPath.startsWith(normalizedDocsPath);
      final inCustom = normalizedCustom != null && normalizedPath.startsWith(normalizedCustom);
      return inDocs || inCustom;
    } catch (e) {
      return true;
    }
  }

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

  void clearCache() {
    _documentsPath = null;
    _projectsPath = null;
    // Keep _customProjectsPath cached; do not clear user preference here
  }

  /// Persist and use a custom projects root path
  Future<Result<void>> setCustomProjectsDirectory(String dirPath) async {
    try {
      final dir = Directory(dirPath);
      if (!await dir.exists()) {
        return Failure('Selected directory does not exist: $dirPath');
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_customRootKey, dirPath);
      _customProjectsPath = dirPath;
      _projectsPath = dirPath;
      return const Success(null);
    } catch (e) {
      return Failure('Failed to set custom projects directory: $e');
    }
  }

  /// Clear custom projects root preference (fallback to default)
  Future<Result<void>> clearCustomProjectsDirectory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_customRootKey);
      _customProjectsPath = null;
      _projectsPath = null; // recompute on next access
      return const Success(null);
    } catch (e) {
      return Failure('Failed to clear custom projects directory: $e');
    }
  }
}
