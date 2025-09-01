import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class ApplyEditsTool implements Tool {
  final EditorActions editor;
  ApplyEditsTool(this.editor);

  @override
  String get name => 'apply_edits';

  @override
  String get description => 'Apply batch edits: array of {start,end,text}.';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'edits': {
            'type': 'array',
            'items': {
              'type': 'object',
              'properties': {
                'start': {'type': 'integer', 'minimum': 0},
                'end': {'type': 'integer', 'minimum': 0},
                'text': {'type': 'string'}
              },
              'required': ['start', 'end', 'text']
            }
          }
        },
        'required': ['edits']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final editsRaw = args['edits'];
    if (editsRaw is! List) return ErrResult('edits must be an array');
    final edits = <Map<String, dynamic>>[];
    for (final e in editsRaw) {
      if (e is Map<String, dynamic>) {
        edits.add(e);
      } else {
        return ErrResult('invalid edit item');
      }
    }
    editor.applyEdits(edits);
    return OkResult(data: {'count': edits.length});
  }
}

