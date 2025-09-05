import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class GetRangeTool implements Tool {
  final EditorActions editor;
  GetRangeTool(this.editor);

  @override
  String get name => 'get_range';

  @override
  String get description => 'Return text for absolute [start, end).';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'start': {'type': 'integer', 'minimum': 0},
          'end': {'type': 'integer', 'minimum': 0},
        },
        'required': ['start', 'end']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final start = args['start'] as int?;
    final end = args['end'] as int?;
    if (start == null || end == null) return ErrResult('start and end required');
    return OkResult(data: editor.getRange(start, end));
  }
}

