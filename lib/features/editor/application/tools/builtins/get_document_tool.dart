import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

/// Return full document content or a clamped slice by absolute offsets.
/// Args:
/// - start (int, optional)
/// - end (int, optional)
/// If neither provided, returns content and length.
class GetDocumentTool implements Tool {
  final EditorActions editor;
  GetDocumentTool(this.editor);

  @override
  String get name => 'get_document';

  @override
  String get description => 'Read document content or a specific absolute range.';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'start': {'type': 'integer', 'minimum': 0},
          'end': {'type': 'integer', 'minimum': 0},
        }
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final start = args['start'] as int?;
    final end = args['end'] as int?;
    if (start != null || end != null) {
      final s = start ?? 0;
      final e = end ?? 1 << 31;
      final range = editor.getRange(s, e);
      return OkResult(data: range);
    }
    return OkResult(data: editor.getDocument());
  }
}

