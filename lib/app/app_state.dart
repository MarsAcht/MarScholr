import 'package:app/features/projects/application/services/recent_activity_service.dart';
import 'package:flutter/material.dart';
import 'package:app/features/projects/application/services/project_service.dart';
// import 'package:app/features/projects/application/services/project_service.dart';
import 'package:app/features/projects/application/services/file_system_service.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/settings/domain/models/user_settings.dart';
import 'package:app/core/services/event_bus.dart';
import 'package:path/path.dart' as path;

class EditorState {
  String currentFile;
  String content;
  int timestamp;

  EditorState({
    required this.currentFile,
    required this.content,
    this.timestamp = 0,
  });

  EditorState copyWith({String? currentFile, String? content, int? timestamp}) {
    return EditorState(
      currentFile: currentFile ?? this.currentFile,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

class PreviewState {
  double zoom;
  int page;
  int totalPages;
  bool loading;

  PreviewState({
    required this.zoom,
    required this.page,
    required this.totalPages,
    required this.loading,
  });

  PreviewState copyWith({
    double? zoom,
    int? page,
    int? totalPages,
    bool? loading,
  }) {
    return PreviewState(
      zoom: zoom ?? this.zoom,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      loading: loading ?? this.loading,
    );
  }
}

class CompilationState {
  String status; // 'idle', 'compiling', 'error'
  List<String> errors;

  CompilationState({required this.status, required this.errors});

  CompilationState copyWith({String? status, List<String>? errors}) {
    return CompilationState(
      status: status ?? this.status,
      errors: errors ?? this.errors,
    );
  }
}

class AppState extends ChangeNotifier {
  // 服务
  final ProjectService _projectService = ProjectService();
  final FileSystemService _fileSystemService = FileSystemService();
  final RecentActivityService _recentActivityService = RecentActivityService();

  // 状态
  EditorState _editor;
  final PreviewState _preview;
  final CompilationState _compilation;
  Project? _currentProject;
  Document? _currentDocument;
  String? _currentTexFile;
  bool _usingFileSystem = false;
  UserSettings? _userSettings;
  String? _siliconflowApiKey;

  // Getters
  EditorState get editor => _editor;
  PreviewState get preview => _preview;
  CompilationState get compilation => _compilation;
  Project? get currentProject => _currentProject;
  Document? get currentDocument => _currentDocument;
  String? get currentTexFile => _currentTexFile;
  bool get usingFileSystem => _usingFileSystem;
  UserSettings? get userSettings => _userSettings;
  String? get siliconflowApiKey => _siliconflowApiKey;
  FileSystemService get fileSystemService => _fileSystemService;
  RecentActivityService get recentActivityService => _recentActivityService;

  AppState({
    required EditorState editor,
    required PreviewState preview,
    required CompilationState compilation,
    Project? currentProject,
    Document? currentDocument,
    String? currentTexFile,
  }) : _editor = editor,
       _preview = preview,
       _compilation = compilation,
       _currentProject = currentProject,
       _currentDocument = currentDocument,
       _currentTexFile = currentTexFile {
    _initFileSystemState();
  }

  // No resources to dispose here

  // 初始化文件系统状态
  Future<void> _initFileSystemState() async {
    // Load user settings first
    await _loadUserSettings();

    final rootPath = await _fileSystemService.getProjectsRootPath();
    final pathExists =
        rootPath != null && await _fileSystemService.pathExists(rootPath);
    _usingFileSystem = pathExists;

    // Force a rebuild of widgets that depend on this state
    notifyListeners();
  }

  // 设置项目根目录
  Future<void> setProjectsRootPath(String path) async {
    await _fileSystemService.setProjectsRootPath(path);
    _usingFileSystem = await _fileSystemService.pathExists(path);
    notifyListeners();
  }

  // 获取所有项目
  Future<List<Project>> getAllProjects() async {
    if (_usingFileSystem) {
      return _fileSystemService.getProjects();
    } else {
      return _projectService.getProjects();
    }
  }

  Future<Map<String, int>> getProjectStats() async {
    final projects = await getAllProjects();

    return {'total': projects.length, 'shared': 0};
  }

  void setCurrentDocument(Document document) {
    _currentDocument = document;
    _currentTexFile = document.filename;
    _loadFileContent();
  }

  Future<void> setCurrentDocumentById(
    String documentId, {
    String? texFile,
  }) async {
    debugPrint(
      'AppState: setCurrentDocumentById called with documentId: $documentId, texFile: $texFile',
    );
    if (_usingFileSystem) {
      // Check if documentId is a direct file path or a directory
      final bool isFilePath = path.extension(documentId).isNotEmpty;

      String filePath;
      String fileName;

      if (isFilePath) {
        // If documentId is already a file path
        filePath = documentId;
        fileName = path.basename(documentId);
      } else {
        // If documentId is a directory
        fileName = texFile ?? 'document.tex';
        filePath = path.join(documentId, fileName);
      }

      debugPrint('AppState: Reading file: $filePath');

      // Set currentTexFile to the actual filename regardless of file type
      _currentTexFile = fileName;

      final content = await _fileSystemService.readFile(filePath);
      final fileExtension = path.extension(fileName).replaceFirst('.', '');

      final document = Document(
        id: filePath, // Store the full file path as the document ID
        title: path.basenameWithoutExtension(fileName),
        createdAt: DateTime.now(),
        lastModified: DateTime.now(),
        file: GeneralFile(content: content, fileType: fileExtension),
        filename: fileName,
      );
      debugPrint('AppState: Setting current document');
      setCurrentDocument(document);
    }
    notifyListeners();
  }

  // Method to update the current file content
  Future<bool> updateCurrentFileContent(String content) async {
    if (_currentDocument == null || _currentTexFile == null) {
      return false;
    }

    if (_usingFileSystem) {
      final projectPath = _currentProject?.id;
      if (projectPath == null) return false;

      final documentPath = _currentDocument!.id;

      String filePath;
      // Check if documentPath is already a file path (has an extension)
      if (path.extension(documentPath).isNotEmpty) {
        filePath = documentPath;
      } else {
        filePath = path.join(documentPath, _currentTexFile!);
      }

      final success = await _fileSystemService.writeFile(filePath, content);
      if (success) {
        _editor = _editor.copyWith(content: content);
        notifyListeners();
      }
      return success;
    } else {
      _editor = _editor.copyWith(content: content);
      notifyListeners();
      return true;
    }
  }

  // Method to create a new document
  Future<void> createNewDocument(String title, String initialContent) async {
    if (!_usingFileSystem || _currentProject == null) return;

    final projectPath = _currentProject!.id;
    final documentId = '$projectPath/$title';

    // Create document directory
    final directory = await _fileSystemService.createDirectory(documentId);
    if (!directory) return;

    // Create main.tex file
    final success = await _fileSystemService.writeFile(
      '$documentId/main.tex',
      initialContent,
    );
    if (!success) return;

    // Directly create and set the document instead of reloading project
    final document = Document(
      id: documentId,
      title: title,
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      file: GeneralFile(content: initialContent, fileType: 'tex'),
      filename: 'main.tex',
    );

    setCurrentDocument(document);
    notifyListeners();
  }

  // Method to delete a document
  Future<void> deleteDocument(String documentId) async {
    if (!_usingFileSystem) return;

    await _fileSystemService.deleteDirectory(documentId);

    // If the deleted document is the current one, clear current document
    if (_currentDocument?.id == documentId) {
      _currentDocument = null;
      _currentTexFile = null;
    }

    // Reload the current project
    if (_currentProject != null) {
      final updatedProject = await _fileSystemService.getProjectById(
        _currentProject!.id,
      );
      if (updatedProject != null) {
        _currentProject = updatedProject;
      }
    }

    notifyListeners();
  }

  // Project-related methods
  Future<Project?> getProjectById(String id) async {
    return await _projectService.getProjectById(id);
  }

  // Set current project
  Future<void> setCurrentProject(Project project) async {
    _currentProject = project;

    // Reset document selection when opening a project
    _currentDocument = null;
    _currentTexFile = null;

    // Clear the editor content
    _editor = _editor.copyWith(
      content: '',
      currentFile: '',
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );

    notifyListeners();
  }

  Future<Project?> createNewProject(String title) async {
    Project? project;

    if (_usingFileSystem) {
      // Create project in file system
      final rootPath = await _fileSystemService.getProjectsRootPath();
      if (rootPath != null) {
        project = await _fileSystemService.createProject(title, rootPath);
      }
    } else {
      // Create project in service
      project = await _projectService.createProject(title);
    }

    if (project != null) {
      _currentProject = project;
      // Notify listeners to update UI in all places that depend on project list
      notifyListeners();
    }

    return project;
  }

  // Method to update current project when it's renamed
  void updateCurrentProjectPath(
    String oldPath,
    String newPath,
    String newTitle,
  ) {
    if (_currentProject != null && _currentProject!.id == oldPath) {
      _currentProject = Project(
        id: newPath,
        title: newTitle,
        createdAt: _currentProject!.createdAt,
        lastModified: DateTime.now(),
        documents: _currentProject!.documents,
        mainDocument: _currentProject!.mainDocument,
      );

      // Fire project renamed event to notify other components (like TabContainer)
      EventBus().fireProjectEvent(
        ProjectRenamedEvent(
          oldProjectId: oldPath,
          newProjectId: newPath,
          newTitle: newTitle,
        ),
      );
      debugPrint(
        '🔄 Fired ProjectRenamedEvent: $oldPath -> $newPath ($newTitle)',
      );

      notifyListeners();
    }
  }

  Future<bool> deleteProject(String projectId) async {
    bool success = false;

    if (_usingFileSystem) {
      debugPrint('🗑️ Attempting to delete project directory: $projectId');

      // Verify the directory exists before deletion
      final exists = await _fileSystemService.exists(projectId);
      if (!exists) {
        debugPrint('❌ Project directory does not exist: $projectId');
        return false;
      }

      // If using file system, delete the project directory
      success = await _fileSystemService.deleteDirectory(projectId);

      // Verify deletion was successful
      if (success) {
        final stillExists = await _fileSystemService.exists(projectId);
        if (stillExists) {
          debugPrint(
            '❌ Project directory still exists after deletion: $projectId',
          );
          success = false;
        } else {
          debugPrint('✅ Project directory successfully deleted: $projectId');
        }
      } else {
        debugPrint('❌ Failed to delete project directory: $projectId');
      }
    } else {
      // Otherwise use the project service
      success = await _projectService.deleteProject(projectId);
    }

    // If the deleted project is the current one, clear current project
    if (success &&
        _currentProject != null &&
        _currentProject!.id == projectId) {
      _currentProject = null;
      _currentDocument = null;
      _currentTexFile = null;
      debugPrint('🔄 Cleared current project state after deletion');
    }

    // Fire project deletion event to notify other components (like TabContainer)
    if (success) {
      EventBus().fireProjectEvent(ProjectDeletedEvent(projectId: projectId));
      debugPrint('🔄 Fired ProjectDeletedEvent for projectId: $projectId');
    }

    // Always notify listeners to update UI in all places that depend on project list
    // This ensures the project count is updated in the home page
    notifyListeners(); // Notify regardless of success to ensure UI is updated

    return success;
  }

  Future<void> addDocumentToProject(String projectId, Document document) async {
    await _projectService.addDocumentToProject(projectId, document);
    // If this is the current project, refresh it
    if (_currentProject != null && _currentProject!.id == projectId) {
      _currentProject = await _projectService.getProjectById(projectId);
    }
    notifyListeners();
  }

  Future<void> setMainDocument(String projectId, String documentId) async {
    await _projectService.setMainDocument(projectId, documentId);
    // If this is the current project, refresh it
    if (_currentProject != null && _currentProject!.id == projectId) {
      _currentProject = await _projectService.getProjectById(projectId);
    }
    notifyListeners();
  }

  // 添加 updateEditor 方法
  void updateEditor(EditorState newEditor) {
    _editor = newEditor;
    notifyListeners();
  }

  // Load user settings from storage
  Future<void> _loadUserSettings() async {
    try {
      _userSettings = await UserSettingsService.loadSettings();
      _siliconflowApiKey = _userSettings?.siliconflowApiKey;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user settings: $e');
    }
  }

  // Update Siliconflow API key
  void setSiliconflowApiKey(String? apiKey) {
    _siliconflowApiKey = apiKey;
    // Also update in user settings
    if (_userSettings != null) {
      final updatedSettings = _userSettings!.copyWith(
        siliconflowApiKey: apiKey,
      );
      UserSettingsService.saveSettings(updatedSettings);
      _userSettings = updatedSettings;
    }
    notifyListeners();
  }

  // Add this method to load file content
  Future<void> _loadFileContent() async {
    if (_currentDocument == null) {
      _editor = _editor.copyWith(content: '');
      return;
    }

    String content = '';
    if (_usingFileSystem) {
      // If the document ID is a file path (ends with a file extension)
      if (path.extension(_currentDocument!.id).isNotEmpty) {
        content = await _fileSystemService.readFile(_currentDocument!.id);
      }
      // If it's a directory and we have a specific file
      else if (_currentTexFile != null) {
        final filePath = path.join(_currentDocument!.id, _currentTexFile!);
        content = await _fileSystemService.readFile(filePath);
      }
    } else {
      // Use the content directly from the GeneralFile object
      content = _currentDocument?.file.content ?? '';
    }

    _editor = _editor.copyWith(
      content: content,
      currentFile: _currentTexFile,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    notifyListeners();
  }
}
