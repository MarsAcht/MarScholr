import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class InsertAtCursorTool implements Tool {
  final EditorActions editor;
  InsertAtCursorTool(this.editor);

  @override
  String get name => 'insert_at_cursor';

  @override
  String get description => 'Insert text at the current cursor (replacing selection if any).';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'text': {'type': 'string'}
        },
        'required': ['text']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final text = (args['text'] ?? '') as String;
    editor.insertAtCursor(text);
    return OkResult(data: {'applied': true});
  }
}

