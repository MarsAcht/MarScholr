typedef ToolArgs = Map<String, dynamic>;

abstract class ToolResult {
  final bool ok;
  final Map<String, dynamic>? data;
  final String? error;

  const ToolResult({required this.ok, this.data, this.error});
}

class OkResult extends ToolResult {
  const OkResult({Map<String, dynamic>? data}) : super(ok: true, data: data);
}

class ErrResult extends ToolResult {
  const ErrResult(String message) : super(ok: false, error: message);
}

abstract class Tool {
  String get name;
  String get description;
  Map<String, dynamic> get parameters; // JSON-schema-like description

  Future<ToolResult> run(ToolArgs args);
}

