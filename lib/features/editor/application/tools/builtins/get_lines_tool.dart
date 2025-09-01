import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class GetLinesTool implements Tool {
  final EditorActions editor;
  GetLinesTool(this.editor);

  @override
  String get name => 'get_lines';

  @override
  String get description => 'Return lines by 0-based inclusive range [startLine, endLine].';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'startLine': {'type': 'integer', 'minimum': 0},
          'endLine': {'type': 'integer', 'minimum': 0},
        },
        'required': ['startLine', 'endLine']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final sl = args['startLine'] as int?;
    final el = args['endLine'] as int?;
    if (sl == null || el == null) return ErrResult('startLine and endLine required');
    return OkResult(data: editor.getLines(sl, el));
  }
}

