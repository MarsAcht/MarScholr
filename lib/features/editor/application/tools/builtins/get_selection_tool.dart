import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class GetSelectionTool implements Tool {
  final EditorActions editor;
  GetSelectionTool(this.editor);

  @override
  String get name => 'get_selection';

  @override
  String get description => 'Return current selection {start, end, text}.';

  @override
  Map<String, dynamic> get parameters => {'type': 'object', 'properties': {}};

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    return OkResult(data: editor.getSelection());
  }
}

