import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:app/app/app_state.dart';
import 'package:app/features/projects/application/services/file_system_service.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';

/// Isolated state for individual project editor instances
/// This prevents different project tabs from interfering with each other
class ProjectEditorState extends ChangeNotifier {
  final Project project;
  final String projectId;
  final FileSystemService _fileSystemService = FileSystemService();
  
  EditorState _editor;
  PreviewState _preview;
  CompilationState _compilation;
  Document? _currentDocument;
  String? _currentTexFile;
  
  // Getters
  EditorState get editor => _editor;
  PreviewState get preview => _preview;
  CompilationState get compilation => _compilation;
  Project get currentProject => project;
  Document? get currentDocument => _currentDocument;
  String? get currentTexFile => _currentTexFile;
  
  ProjectEditorState({
    required this.project,
    required this.projectId,
    EditorState? editor,
    PreviewState? preview,
    CompilationState? compilation,
  }) : _editor = editor ?? EditorState(
         currentFile: '',
         content: '',
         timestamp: DateTime.now().millisecondsSinceEpoch,
       ),
       _preview = preview ?? PreviewState(
         zoom: 0.92,
         page: 1,
         totalPages: 1,
         loading: false,
       ),
       _compilation = compilation ?? CompilationState(
         status: 'idle',
         errors: [],
       );
  
  /// Update editor state
  void updateEditor({
    String? currentFile,
    String? content,
    int? timestamp,
  }) {
    _editor = _editor.copyWith(
      currentFile: currentFile,
      content: content,
      timestamp: timestamp,
    );
    notifyListeners();
  }
  
  /// Update preview state
  void updatePreview({
    double? zoom,
    int? page,
    int? totalPages,
    bool? loading,
  }) {
    _preview = _preview.copyWith(
      zoom: zoom,
      page: page,
      totalPages: totalPages,
      loading: loading,
    );
    notifyListeners();
  }
  
  /// Update compilation state
  void updateCompilation({
    String? status,
    List<String>? errors,
  }) {
    _compilation = _compilation.copyWith(
      status: status,
      errors: errors,
    );
    notifyListeners();
  }
  
  /// Set current document for this editor
  Future<void> setCurrentDocument(Document document, String? texFile) async {
    _currentDocument = document;
    _currentTexFile = texFile;
    
    // Load file content
    await _loadFileContent();
    
    notifyListeners();
  }
  
  /// Update file content and save to disk
  Future<bool> updateFileContent(String content) async {
    if (_currentDocument == null || _currentTexFile == null) {
      return false;
    }
    
    try {
      String filePath;
      // Check if document ID is already a file path (has an extension)
      if (path.extension(_currentDocument!.id).isNotEmpty) {
        filePath = _currentDocument!.id;
      } else {
        filePath = path.join(_currentDocument!.id, _currentTexFile!);
      }
      
      // Write to file system
      final success = await _fileSystemService.writeFile(filePath, content);
      
      if (success) {
        // Update in-memory state only if file write was successful
        updateEditor(
          content: content,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
      }
      
      return success;
    } catch (e) {
      debugPrint('Error saving file: $e');
      return false;
    }
  }
  
  /// Start compilation
  void startCompilation() {
    updateCompilation(status: 'compiling', errors: []);
  }
  
  /// Complete compilation successfully
  void completeCompilation() {
    updateCompilation(status: 'success', errors: []);
  }
  
  /// Complete compilation with errors
  void completeCompilationWithErrors(List<String> errors) {
    updateCompilation(status: 'error', errors: errors);
  }
  
  /// Load file content from the document
  Future<void> _loadFileContent() async {
    if (_currentDocument == null) {
      updateEditor(
        content: '',
        currentFile: '',
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      return;
    }

    String content = '';
    // If the document ID is a file path (ends with a file extension)
    if (path.extension(_currentDocument!.id).isNotEmpty) {
      content = await _fileSystemService.readFile(_currentDocument!.id);
    } 
    // If it's a directory and we have a specific file
    else if (_currentTexFile != null) {
      final filePath = path.join(_currentDocument!.id, _currentTexFile!);
      content = await _fileSystemService.readFile(filePath);
    }
    // Fallback to using content from GeneralFile object
    else {
      content = _currentDocument?.file.content ?? '';
    }

    updateEditor(
      content: content,
      currentFile: _currentTexFile,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
  }
  
}
