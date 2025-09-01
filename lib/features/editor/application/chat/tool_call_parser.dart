import 'dart:convert';
import 'package:app/features/editor/application/tools/tool_registry.dart';

class ToolCallParserResult {
  final List<Map<String, dynamic>> calls; // [{tool:String,args:Map}]
  final List<Map<String, dynamic>> results; // tool results in order

  ToolCallParserResult({required this.calls, required this.results});
}

/// Simple JSON-based tool call runner:
/// - Accepts either a single object {tool, args} or an array of such objects.
/// - Executes sequentially via the provided registry.
class ToolCallParser {
  static Future<ToolCallParserResult> run(String input, ToolRegistry registry) async {
    dynamic decoded;
    try {
      decoded = jsonDecode(input);
    } catch (e) {
      throw FormatException('Invalid JSON: $e');
    }

    final calls = <Map<String, dynamic>>[];
    if (decoded is Map<String, dynamic>) {
      calls.add(decoded);
    } else if (decoded is List) {
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          calls.add(item);
        } else {
          throw FormatException('Array items must be objects');
        }
      }
    } else {
      throw FormatException('Root must be an object or array');
    }

    final results = <Map<String, dynamic>>[];
    for (final call in calls) {
      final name = call['tool'] as String?;
      if (name == null) {
        results.add({'ok': false, 'error': 'Missing tool name'});
        continue;
      }
      final tool = registry.get(name);
      if (tool == null) {
        results.add({'ok': false, 'error': 'Unknown tool: $name'});
        continue;
      }
      final args = (call['args'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      try {
        final res = await tool.run(args);
        results.add({'tool': name, 'ok': res.ok, 'data': res.data, 'error': res.error});
      } catch (e) {
        results.add({'tool': name, 'ok': false, 'error': e.toString()});
      }
    }

    return ToolCallParserResult(calls: calls, results: results);
  }
}
