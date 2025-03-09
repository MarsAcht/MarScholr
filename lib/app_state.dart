import 'package:flutter/material.dart';
import 'services/project_service.dart';
import 'services/file_system_service.dart';
import 'models/document.dart';
import 'models/project.dart';
import 'package:path/path.dart' as path;

class CursorPosition {
  final int line;
  final int column;

  CursorPosition({required this.line, required this.column});
}

class TextSelection {
  final int startLine;
  final int startColumn;
  final int endLine;
  final int endColumn;

  TextSelection({
    required this.startLine,
    required this.startColumn,
    required this.endLine,
    required this.endColumn,
  });
}

class EditorState {
  String currentFile;
  String content;
  CursorPosition cursor;
  TextSelection? selection;
  int timestamp;

  EditorState({
    required this.currentFile,
    required this.content,
    required this.cursor,
    this.selection,
    this.timestamp = 0,
  });

  EditorState copyWith({
    String? currentFile,
    String? content,
    CursorPosition? cursor,
    TextSelection? selection,
    int? timestamp,
  }) {
    return EditorState(
      currentFile: currentFile ?? this.currentFile,
      content: content ?? this.content,
      cursor: cursor ?? this.cursor,
      selection: selection ?? this.selection,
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

  CompilationState({
    required this.status,
    required this.errors,
  });

  CompilationState copyWith({
    String? status,
    List<String>? errors,
  }) {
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
  
  // 状态
  EditorState _editor;
  PreviewState _preview;
  CompilationState _compilation;
  Project? _currentProject;
  Document? _currentDocument;
  String? _currentTexFile;
  bool _usingFileSystem = false;
  
  // Getters
  EditorState get editor => _editor;
  PreviewState get preview => _preview;
  CompilationState get compilation => _compilation;
  Project? get currentProject => _currentProject;
  Document? get currentDocument => _currentDocument;
  String? get currentTexFile => _currentTexFile;
  bool get usingFileSystem => _usingFileSystem;
  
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

  @override
  void dispose() {
    super.dispose();
  }
  
  // 初始化文件系统状态
  Future<void> _initFileSystemState() async {
    final rootPath = await _fileSystemService.getProjectsRootPath();
    _usingFileSystem = rootPath != null && await _fileSystemService.pathExists(rootPath);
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
  
  // Get recent projects
  Future<List<Project>> getRecentProjects({int limit = 3}) async {
    final projects = await getAllProjects();
    projects.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return projects.take(limit).toList();
  }
  
  Future<Map<String, int>> getProjectStats() async {
    final projects = await getAllProjects();
    final recent = await getRecentProjects(limit: 5);
    
    return {
      'total': projects.length,
      'recent': recent.length,
      'shared': 0,
    };
  }
  
  Future<void> setCurrentDocument(String documentId, {String? texFile}) async {
    if (_currentProject == null) return;
    
    Document? document;
    
    // 在项目的文档列表中查找
    for (var doc in _currentProject!.documents) {
      if (doc.id == documentId) {
        document = doc;
        break;
      }
    }
    
    if (document != null) {
      _currentDocument = document;
      
      // 设置当前文件
      if (texFile != null) {
        _currentTexFile = texFile;
      } else if (document.mainFile != null) {
        _currentTexFile = document.mainFile;
      } else if (document.files.isNotEmpty) {
        _currentTexFile = document.files.first.name;
      } else {
        _currentTexFile = null;
      }
      
      // 更新编辑器内容
      await _updateEditorContent();
      
      notifyListeners();
    }
  }

  // Method to update the current file content
  Future<bool> updateCurrentFileContent(String content) async {
    if (_currentDocument == null || _currentTexFile == null) {
      return false;
    }
    
    if (_usingFileSystem) {
      // 写入文件系统
      final projectPath = _currentProject?.id;
      if (projectPath == null) return false;
      
      final documentPath = _currentDocument!.id;
      
      // Fix: Use proper path joining instead of string concatenation
      String filePath;
      
      // Check if the document ID is already a full file path
      if (documentPath.endsWith('.tex')) {
        // If it's already a file path, use it directly
        filePath = documentPath;
      } else {
        // Otherwise join the document path with the tex file name
        filePath = path.join(documentPath, _currentTexFile!);
      }
      
      print('Saving file to: $filePath');
      final success = await _fileSystemService.writeFile(filePath, content);
      if (success) {
        _editor = _editor.copyWith(content: content);
        notifyListeners();
      }
      return success;
    } else {
      // 直接更新编辑器内容，但不保存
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
    final success = await _fileSystemService.writeFile('$documentId/main.tex', initialContent);
    if (!success) return;
    
    // Reload the current project to get the new document
    final updatedProject = await _fileSystemService.getProjectById(projectPath);
    if (updatedProject != null) {
      _currentProject = updatedProject;
      
      // Find the new document in the updated project
      for (var doc in updatedProject.documents) {
        if (doc.id == documentId) {
          await setCurrentDocument(doc.id);
          break;
        }
      }
    }
    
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
      final updatedProject = await _fileSystemService.getProjectById(_currentProject!.id);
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
      cursor: CursorPosition(line: 0, column: 0),
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    
    notifyListeners();
  }
  
  Future<Project> createNewProject(String title, String description) async {
    final project = await _projectService.createProject(title, description);
    _currentProject = project;
    notifyListeners();
    return project;
  }
  
  Future<void> deleteProject(String projectId) async {
    await _projectService.deleteProject(projectId);
    // If the deleted project is the current one, clear current project
    if (_currentProject != null && _currentProject!.id == projectId) {
      _currentProject = null;
      _currentDocument = null;
      _currentTexFile = null;
    }
    notifyListeners();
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
  
  // 更新编辑器内容
  Future<void> _updateEditorContent() async {
    if (_currentDocument == null || _currentTexFile == null) {
      _editor = _editor.copyWith(content: '');
      return;
    }
    
    String content = '';
    
    // 查找文件内容
    if (_usingFileSystem) {
      // 从本地文件系统读取
      final documentPath = _currentDocument!.id;
      String filePath;
      
      // Check if the document ID is already a full file path
      if (documentPath.endsWith('.tex')) {
        // If it's already a file path, use the directory as document path
        filePath = documentPath;
      } else {
        // Otherwise join the document path with the tex file name
        filePath = path.join(documentPath, _currentTexFile!);
      }
      
      content = await _fileSystemService.readFile(filePath);
      // Print debug info
      print('Reading file: $filePath');
      print('Content length: ${content.length}');
    } else {
      // 从内存中查找
      for (var file in _currentDocument!.files) {
        if (file.name == _currentTexFile) {
          content = file.content;
          break;
        }
      }
    }
    
    _editor = _editor.copyWith(
      currentFile: _currentTexFile,
      content: content,
      cursor: CursorPosition(line: 0, column: 0),
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
    
    notifyListeners();
  }

  // 添加 updateEditor 方法
  void updateEditor(EditorState newEditor) {
    _editor = newEditor;
    notifyListeners();
  }
} 