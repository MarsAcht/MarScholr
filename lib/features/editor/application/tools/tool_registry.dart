import 'tool.dart';

class ToolRegistry {
  final Map<String, Tool> _tools = {};

  void register(Tool tool) {
    _tools[tool.name] = tool;
  }

  Tool? get(String name) => _tools[name];

  List<Map<String, dynamic>> listSchemas() {
    return _tools.values
        .map((t) => {
              'tool': t.name,
              'description': t.description,
              'parameters': t.parameters,
            })
        .toList();
  }
}

