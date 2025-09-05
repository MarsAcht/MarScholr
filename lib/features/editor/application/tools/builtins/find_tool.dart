import 'package:app/features/editor/application/bridge/editor_actions.dart';
import '../tool.dart';

class FindTool implements Tool {
  final EditorActions editor;
  FindTool(this.editor);

  @override
  String get name => 'find';

  @override
  String get description => 'Find occurrences of a query and return match ranges.';

  @override
  Map<String, dynamic> get parameters => {
        'type': 'object',
        'properties': {
          'query': {'type': 'string'},
          'caseSensitive': {'type': 'boolean'},
          'wholeWord': {'type': 'boolean'},
          'regex': {'type': 'boolean'},
          'limit': {'type': 'integer', 'minimum': 1},
        },
        'required': ['query']
      };

  @override
  Future<ToolResult> run(ToolArgs args) async {
    if (!editor.isReady) return ErrResult('Editor not ready');
    final query = (args['query'] ?? '') as String;
    if (query.isEmpty) return ErrResult('query required');
    final caseSensitive = (args['caseSensitive'] as bool?) ?? false;
    final wholeWord = (args['wholeWord'] as bool?) ?? false;
    final regex = (args['regex'] as bool?) ?? false;
    final limit = (args['limit'] as int?) ?? 200;

    final text = editor.getDocument()['content'] as String;
    final matches = <Map<String, int>>[];

    if (regex) {
      final pattern = wholeWord ? r'\b' + query + r'\b' : query;
      final reg = RegExp(pattern, caseSensitive: caseSensitive, multiLine: true);
      for (final m in reg.allMatches(text)) {
        matches.add({'start': m.start, 'end': m.end});
        if (matches.length >= limit) break;
      }
    } else {
      final source = caseSensitive ? text : text.toLowerCase();
      final needle = caseSensitive ? query : query.toLowerCase();
      int idx = 0;
      while (true) {
        final found = source.indexOf(needle, idx);
        if (found < 0) break;
        final start = found;
        final end = found + needle.length;
        if (wholeWord) {
          final okLeft = start == 0 || !_isWordChar(source.codeUnitAt(start - 1));
          final okRight = end >= source.length || !_isWordChar(source.codeUnitAt(end));
          if (!(okLeft && okRight)) {
            idx = end;
            continue;
          }
        }
        matches.add({'start': start, 'end': end});
        if (matches.length >= limit) break;
        idx = end;
      }
    }

    return OkResult(data: {'matches': matches, 'count': matches.length});
  }

  bool _isWordChar(int code) {
    // ASCII letters, numbers, underscore
    return (code >= 48 && code <= 57) || // 0-9
        (code >= 65 && code <= 90) || // A-Z
        (code >= 97 && code <= 122) || // a-z
        code == 95; // _
  }
}

