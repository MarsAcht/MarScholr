import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class ReplaceRangeTool implements Tool {
  final EditorActions editor;
  ReplaceRangeTool(this.editor);

  @override
  String get name => 'replace_range';

  @override
  String get description => 'Replace text in absolute [start,end) range.';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'start': {'type': 'integer', 'minimum': 0},
          'end': {'type': 'integer', 'minimum': 0},
          'text': {'type': 'string'}
        },
        'required': ['start', 'end', 'text']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final start = args['start'] as int?;
    final end = args['end'] as int?;
    final text = (args['text'] ?? '') as String;
    if (start == null || end == null) {
      return ErrResult('start and end are required');
    }
    editor.replaceRange(start, end, text);
    return OkResult(data: {'applied': true});
  }
}

