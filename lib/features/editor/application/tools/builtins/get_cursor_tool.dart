import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class GetCursorTool implements Tool {
  final EditorActions editor;
  GetCursorTool(this.editor);

  @override
  String get name => 'get_cursor';

  @override
  String get description => 'Return current cursor {offset, line, column}.';

  @override
  Map<String, dynamic> get parameters => {'type': 'object', 'properties': {}};

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    return OkResult(data: editor.getCursor());
  }
}

