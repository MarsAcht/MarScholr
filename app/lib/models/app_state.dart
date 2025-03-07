import 'package:flutter/material.dart';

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

  AppState({
    required this.editor,
    required this.preview,
    required this.compilation,
    this.isVisualEditor = false,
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
} 