import 'package:flutter/material.dart';
import '../services/document_service.dart';
import '../services/project_service.dart';
import '../services/file_system_service.dart';
import 'document.dart';
import 'project.dart';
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
  final DocumentService _documentService = DocumentService();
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
  
  // Document-related methods
  Future<List<Document>> getAllDocuments() async {
    return await _documentService.getDocuments();
  }
  
  Future<List<Document>> getRecentDocuments({int limit = 3}) async {
    return await _documentService.getRecentDocuments(limit: limit);
  }
  
  Future<Document?> getDocumentById(String id) async {
    return await _documentService.getDocumentById(id);
  }
  
  Future<void> setCurrentDocument(String documentId, {String? texFile}) async {
    if (_currentProject == null) return;
    
    Document? document;
    
    if (_usingFileSystem) {
      // 在项目的文档列表中查找
      for (var doc in _currentProject!.documents) {
        if (doc.id == documentId) {
          document = doc;
          break;
        }
      }
    } else {
      // 使用服务查找
      document = await _documentService.getDocumentById(documentId);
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
  
  Future<Map<String, int>> getDocumentStats() async {
    return await _documentService.getDocumentStats();
  }
  
  Future<List<String>> getAllCategories() async {
    return await _documentService.getAllCategories();
  }
  
  Future<List<Document>> getDocumentsByCategory(String category) async {
    return await _documentService.getDocumentsByCategory(category);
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
      final filePath = '$documentPath/$_currentTexFile';
      
      final success = await _fileSystemService.writeFile(filePath, content);
      if (success) {
        _editor = _editor.copyWith(content: content);
        notifyListeners();
      }
      return success;
    } else {
      // 更新内存中的文档
      _editor = _editor.copyWith(content: content);
      await _documentService.updateFile(
        _currentDocument!.id, 
        _currentTexFile!, 
        content,
      );
      notifyListeners();
      return true;
    }
  }
  
  // Method to create a new document
  Future<void> createNewDocument(String title, String initialContent) async {
    final document = await _documentService.createDocument(title, initialContent);
    await setCurrentDocument(document.id);
    notifyListeners();
  }
  
  // Method to delete a document
  Future<void> deleteDocument(String documentId) async {
    await _documentService.deleteDocument(documentId);
    // If the deleted document is the current one, clear current document
    if (_currentDocument != null && _currentDocument!.id == documentId) {
      _currentDocument = null;
      _currentTexFile = null;
    }
    notifyListeners();
  }
  
  // Project-related methods
  Future<Project?> getProjectById(String id) async {
    return await _projectService.getProjectById(id);
  }
  
  Future<void> setCurrentProject(Project project) async {
    _currentProject = project;
    _currentDocument = null;
    _currentTexFile = null;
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
      final filePath = path.join(documentPath, _currentTexFile!);
      content = await _fileSystemService.readFile(filePath);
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