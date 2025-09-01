import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';

/// A bridge exposing safe operations on the code editor.
///
/// Editor creates this and registers its `CodeLineEditingController` so
/// external callers (tools, orchestrators) can read/write content and selection.
class EditorActions extends ChangeNotifier {
  CodeLineEditingController? _controller;

  /// Register the active editor controller (called by Editor widget).
  void registerController(CodeLineEditingController controller) {
    _controller = controller;
    notifyListeners();
  }

  /// Unregister controller (called by Editor dispose).
  void unregisterController(CodeLineEditingController controller) {
    if (identical(_controller, controller)) {
      _controller = null;
      notifyListeners();
    }
  }

  bool get isReady => _controller != null;

  /// Get current cursor position {offset, line, column}.
  Map<String, int> getCursor() {
    final ctrl = _requireController();
    final sel = ctrl.selection;
    final text = ctrl.text;
    final abs = _lineOffsetToAbs(text, sel.extentIndex, sel.extentOffset);
    final lc = _absToLineOffset(text, abs);
    return {'offset': abs, 'line': lc.line, 'column': lc.col};
  }

  /// Get the full document content and length.
  Map<String, dynamic> getDocument() {
    final ctrl = _requireController();
    final text = ctrl.text;
    return {
      'content': text,
      'length': text.length,
    };
  }

  /// Get substring for absolute [start, end) (clamped).
  Map<String, dynamic> getRange(int start, int end) {
    final ctrl = _requireController();
    final text = ctrl.text;
    final s = start.clamp(0, text.length);
    final e = end.clamp(s, text.length);
    return {'start': s, 'end': e, 'text': text.substring(s, e)};
  }

  /// Get lines by 0-based inclusive range [startLine, endLine].
  Map<String, dynamic> getLines(int startLine, int endLine) {
    final ctrl = _requireController();
    final text = ctrl.text;
    final lines = text.split('\n');
    final maxIndex = lines.isEmpty ? 0 : lines.length - 1;
    final s = startLine.clamp(0, maxIndex);
    final e = endLine.clamp(s, maxIndex);
    final slice = lines.sublist(s, e + 1);
    return {
      'startLine': s,
      'endLine': e,
      'lines': slice,
      'text': slice.join('\n'),
    };
  }

  /// Get line count and total length.
  Map<String, int> getDocumentStats() {
    final ctrl = _requireController();
    final text = ctrl.text;
    final lines = text.isEmpty ? 0 : '\n'.allMatches(text).length + 1;
    return {'length': text.length, 'lineCount': lines};
  }

  /// Get context around a center offset with before/after sizes.
  Map<String, dynamic> getContext({required int center, int before = 2000, int after = 2000}) {
    final ctrl = _requireController();
    final text = ctrl.text;
    final c = center.clamp(0, text.length);
    final s = (c - before).clamp(0, text.length);
    final e = (c + after).clamp(s, text.length);
    return {'start': s, 'end': e, 'center': c, 'text': text.substring(s, e)};
  }

  /// Get current selection range and text as absolute offsets.
  Map<String, dynamic> getSelection() {
    final ctrl = _requireController();
    final sel = ctrl.selection;
    final text = ctrl.text;
    final range = _selectionAbsRange(sel, text);
    final start = range.start;
    final end = range.end;
    final selected = start < end ? text.substring(start, end) : '';
    return {'start': start, 'end': end, 'text': selected};
  }

  /// Programmatically set selection.
  void setSelection(int start, int end) {
    final ctrl = _requireController();
    final text = ctrl.text;
    final s = start.clamp(0, text.length);
    final e = end.clamp(0, text.length);
    final sp = _absToLineOffset(text, s);
    final ep = _absToLineOffset(text, e);
    ctrl.selection = CodeLineSelection(
      baseIndex: sp.line,
      baseOffset: sp.col,
      extentIndex: ep.line,
      extentOffset: ep.col,
    );
  }

  /// Replace the current selection with given text.
  void replaceSelection(String replacement) {
    final ctrl = _requireController();
    final current = ctrl.text;
    final range = _selectionAbsRange(ctrl.selection, current);
    final s = range.start;
    final e = range.end;
    final newText = current.replaceRange(s, e, replacement);
    ctrl.text = newText;
    _collapseSelectionAtAbs(ctrl, s + replacement.length);
  }

  /// Replace an absolute range with text.
  void replaceRange(int start, int end, String replacement) {
    final ctrl = _requireController();
    final current = ctrl.text;
    final s = start.clamp(0, current.length);
    final e = end.clamp(s, current.length);
    final newText = current.replaceRange(s, e, replacement);
    ctrl.text = newText;
    _collapseSelectionAtAbs(ctrl, s + replacement.length);
  }

  /// Insert text at cursor (replaces selection if any).
  void insertAtCursor(String text) {
    final ctrl = _requireController();
    final range = _selectionAbsRange(ctrl.selection, ctrl.text);
    final s = range.start;
    final e = range.end;
    replaceRange(s, e, text);
  }

  /// Apply multiple edits atomically (from last to first to preserve indices).
  /// Each edit: {start:int, end:int, text:String}
  void applyEdits(List<Map<String, dynamic>> edits) {
    final ctrl = _requireController();
    // Sort descending by start to avoid shifting later ranges
    final sorted = List<Map<String, dynamic>>.from(edits)
      ..sort((a, b) => (b['start'] as int).compareTo(a['start'] as int));
    var content = ctrl.text;
    for (final e in sorted) {
      final s = (e['start'] as int).clamp(0, content.length);
      final en = (e['end'] as int).clamp(s, content.length);
      final repl = (e['text'] ?? '') as String;
      content = content.replaceRange(s, en, repl);
    }
    ctrl.text = content;
    // Place cursor at end of last-applied edit start
    if (sorted.isNotEmpty) {
      final s0 = (sorted.last['start'] as int).clamp(0, content.length);
      _collapseSelectionAtAbs(ctrl, s0);
    }
  }

  // --- helpers ---
  void _collapseSelectionAtAbs(CodeLineEditingController ctrl, int abs) {
    final text = ctrl.text;
    final p = _absToLineOffset(text, abs.clamp(0, text.length));
    ctrl.selection = CodeLineSelection(
      baseIndex: p.line,
      baseOffset: p.col,
      extentIndex: p.line,
      extentOffset: p.col,
    );
  }

  /// Convert absolute offset to (line, column) within text.
  _LineCol _absToLineOffset(String text, int abs) {
    int line = 0;
    int idx = 0;
    while (idx < abs && idx < text.length) {
      final ch = text.codeUnitAt(idx);
      if (ch == 10) { // '\n'
        line++;
      }
      idx++;
    }
    // Find start of current line
    int lineStart = 0;
    int curLine = 0;
    for (int i = 0; i < idx && i < text.length; i++) {
      if (text.codeUnitAt(i) == 10) {
        curLine++;
        if (curLine == line) {
          lineStart = i + 1;
        }
      }
    }
    final col = idx - lineStart;
    return _LineCol(line, col);
  }

  /// Compute absolute [start,end) from CodeLineSelection.
  _IntPair _selectionAbsRange(CodeLineSelection sel, String text) {
    final b = _lineOffsetToAbs(text, sel.baseIndex, sel.baseOffset);
    final e = _lineOffsetToAbs(text, sel.extentIndex, sel.extentOffset);
    final start = b <= e ? b : e;
    final end = b <= e ? e : b;
    return _IntPair(start, end);
  }

  int _lineOffsetToAbs(String text, int line, int col) {
    int curLine = 0;
    int idx = 0;
    while (idx < text.length && curLine < line) {
      if (text.codeUnitAt(idx) == 10) curLine++;
      idx++;
    }
    return (idx + col).clamp(0, text.length);
  }

  CodeLineEditingController _requireController() {
    final c = _controller;
    if (c == null) {
      throw StateError('EditorActions: controller not registered');
    }
    return c;
  }
}

class _LineCol {
  final int line;
  final int col;
  _LineCol(this.line, this.col);
}

class _IntPair {
  final int start;
  final int end;
  _IntPair(this.start, this.end);
}
