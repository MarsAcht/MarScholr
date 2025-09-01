import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class GetContextTool implements Tool {
  final EditorActions editor;
  GetContextTool(this.editor);

  @override
  String get name => 'get_context';

  @override
  String get description => 'Return a context window around a center offset.';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'center': {'type': 'integer', 'minimum': 0},
          'before': {'type': 'integer', 'minimum': 0},
          'after': {'type': 'integer', 'minimum': 0},
        },
        'required': ['center']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final center = args['center'] as int?;
    if (center == null) return ErrResult('center required');
    final before = (args['before'] as int?) ?? 2000;
    final after = (args['after'] as int?) ?? 2000;
    return OkResult(data: editor.getContext(center: center, before: before, after: after));
  }
}

