import 'package:flutter/material.dart';
import '../services/document_service.dart';
import '../services/project_service.dart';
import 'document.dart';
import 'project.dart';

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
  EditorState editor;
  PreviewState preview;
  CompilationState compilation;
  bool isVisualEditor;
  
  // Document-related state
  final DocumentService _documentService = DocumentService();
  Document? currentDocument;
  String? currentTexFile;
  
  // Project-related state
  final ProjectService _projectService = ProjectService();
  Project? currentProject;

  AppState({
    required this.editor,
    required this.preview,
    required this.compilation,
    this.isVisualEditor = false,
    this.currentDocument,
    this.currentTexFile,
    this.currentProject,
  });

  void updateEditor(EditorState newEditor) {
    editor = newEditor;
    notifyListeners();
  }

  void updatePreview(PreviewState newPreview) {
    preview = newPreview;
    notifyListeners();
  }

  void updateCompilation(CompilationState newCompilation) {
    compilation = newCompilation;
    notifyListeners();
  }

  void toggleEditorMode() {
    isVisualEditor = !isVisualEditor;
    notifyListeners();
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
    currentDocument = await _documentService.getDocumentById(documentId);
    
    if (currentDocument != null) {
      // Default to main.tex if no file specified
      currentTexFile = texFile ?? currentDocument!.mainFile ?? 'main.tex';
      
      // Find the content of the current file
      final file = currentDocument!.files.firstWhere(
        (file) => file.name == currentTexFile,
        orElse: () => currentDocument!.files.first,
      );
      
      // Update the editor state
      editor = editor.copyWith(
        currentFile: currentTexFile,
        content: file.content,
        cursor: CursorPosition(line: 0, column: 0),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      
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
  Future<void> updateCurrentFileContent(String newContent) async {
    if (currentDocument != null && currentTexFile != null) {
      await _documentService.updateFile(
        currentDocument!.id,
        currentTexFile!,
        newContent,
      );
      
      // Update the editor state to reflect the changes
      editor = editor.copyWith(content: newContent);
      notifyListeners();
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
    if (currentDocument != null && currentDocument!.id == documentId) {
      currentDocument = null;
      currentTexFile = null;
    }
    notifyListeners();
  }
  
  // Project-related methods
  Future<List<Project>> getAllProjects() async {
    return await _projectService.getProjects();
  }
  
  Future<Project?> getProjectById(String id) async {
    return await _projectService.getProjectById(id);
  }
  
  Future<void> setCurrentProject(String projectId) async {
    currentProject = await _projectService.getProjectById(projectId);
    
    if (currentProject != null) {
      // Find the main document or default to the first one
      String? mainDocId = currentProject!.mainDocument;
      
      if (mainDocId == null && currentProject!.documents.isNotEmpty) {
        mainDocId = currentProject!.documents.first.id;
      }
      
      if (mainDocId != null) {
        // Set the main document as current
        await setCurrentDocument(mainDocId);
      }
      
      notifyListeners();
    }
  }
  
  Future<Project> createNewProject(String title, String description) async {
    final project = await _projectService.createProject(title, description);
    currentProject = project;
    notifyListeners();
    return project;
  }
  
  Future<void> deleteProject(String projectId) async {
    await _projectService.deleteProject(projectId);
    // If the deleted project is the current one, clear current project
    if (currentProject != null && currentProject!.id == projectId) {
      currentProject = null;
      currentDocument = null;
      currentTexFile = null;
    }
    notifyListeners();
  }
  
  Future<void> addDocumentToProject(String projectId, Document document) async {
    await _projectService.addDocumentToProject(projectId, document);
    // If this is the current project, refresh it
    if (currentProject != null && currentProject!.id == projectId) {
      currentProject = await _projectService.getProjectById(projectId);
    }
    notifyListeners();
  }
  
  Future<void> setMainDocument(String projectId, String documentId) async {
    await _projectService.setMainDocument(projectId, documentId);
    // If this is the current project, refresh it
    if (currentProject != null && currentProject!.id == projectId) {
      currentProject = await _projectService.getProjectById(projectId);
    }
    notifyListeners();
  }
} 