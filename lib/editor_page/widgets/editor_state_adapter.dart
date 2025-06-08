import 'package:flutter/material.dart';
import '../../app_state.dart';
import '../models/project_editor_state.dart';
import '../../project_page/models/project.dart';
import '../models/document.dart';

/// Adapter that makes ProjectEditorState compatible with Editor widget
/// This allows the Editor to work with isolated project state
class EditorStateAdapter extends ChangeNotifier {
  final ProjectEditorState _projectState;
  
  EditorStateAdapter(this._projectState) {
    _projectState.addListener(_onProjectStateChanged);
  }
  
  void _onProjectStateChanged() {
    notifyListeners();
  }
  
  // Expose ProjectEditorState properties in AppState-compatible format
  EditorState get editor => _projectState.editor;
  PreviewState get preview => _projectState.preview;
  CompilationState get compilation => _projectState.compilation;
  Project? get currentProject => _projectState.currentProject;
  Document? get currentDocument => _projectState.currentDocument;
  String? get currentTexFile => _projectState.currentTexFile;
  
  // Delegate method calls to ProjectEditorState
  void updateEditor(EditorState newState) {
    _projectState.updateEditor(
      currentFile: newState.currentFile,
      content: newState.content,
      timestamp: newState.timestamp,
    );
  }
  
  void updatePreview({
    double? zoom,
    int? page,
    int? totalPages,
    bool? loading,
  }) {
    _projectState.updatePreview(
      zoom: zoom,
      page: page,
      totalPages: totalPages,
      loading: loading,
    );
  }
  
  void updateCompilation({
    String? status,
    List<String>? errors,
  }) {
    _projectState.updateCompilation(
      status: status,
      errors: errors,
    );
  }
  
  Future<bool> updateCurrentFileContent(String content) async {
    _projectState.updateFileContent(content);
    return true; // Always return success for now
  }
  
  @override
  void dispose() {
    _projectState.removeListener(_onProjectStateChanged);
    super.dispose();
  }
}