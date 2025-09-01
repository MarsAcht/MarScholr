import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class ReplaceSelectionTool implements Tool {
  final EditorActions editor;
  ReplaceSelectionTool(this.editor);

  @override
  String get name => 'replace_selection';

  @override
  String get description => 'Replace current selection with provided text.';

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
    editor.replaceSelection(text);
    return OkResult(data: {'applied': true});
  }
}

