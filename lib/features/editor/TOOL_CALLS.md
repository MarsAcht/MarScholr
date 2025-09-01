# Editor Tool Calls

This document describes the editor tools currently available, their parameters, and how to invoke them via the Tool Console on the editor page (no AI required).

## Overview

The editor exposes a small tool-calling layer that can programmatically read and modify the text in the code editor. Tools are simple JSON-invoked functions executed inside the app. They operate on absolute character offsets within the current document and are backed by `EditorActions`.

Files of interest:
- `lib/features/editor/application/bridge/editor_actions.dart`
- `lib/features/editor/application/tools/tool.dart`
- `lib/features/editor/application/tools/tool_registry.dart`
- `lib/features/editor/application/tools/builtins/*.dart`
- `lib/features/editor/application/chat/tool_call_parser.dart`
- UI entry point: `lib/features/editor/presentation/widgets/editor.dart` (Tool Console)

## Calling Format

Provide a JSON object or array describing tool calls:

Single call:
{"tool":"replace_selection","args":{"text":"AI changed"}}

Multiple calls executed in order:
[{"tool":"replace_range","args":{"start":0,"end":5,"text":"Hi"}},{"tool":"insert_at_cursor","args":{"text":" world"}}]

The Tool Console executes the JSON and displays a compact result summary.

## Tools


### replace_selection
- Description: Replace the current selection with the provided text. If no selection, inserts at cursor.
- Parameters:
  - text: string (required)
- Example:
{"tool":"replace_selection","args":{"text":"New text"}}

### replace_range
- Description: Replace text in absolute [start, end) range.
- Parameters:
  - start: integer >= 0 (required)
  - end: integer >= 0 (required). If end < start, it is clamped internally to start.
  - text: string (required)
- Example:
{"tool":"replace_range","args":{"start":0,"end":5,"text":"Intro"}}

### insert_at_cursor
- Description: Insert text at the current cursor (replaces selection if any).
- Parameters:
  - text: string (required)
- Example:
{"tool":"insert_at_cursor","args":{"text":"\\section{Introduction}"}}

### apply_edits
- Description: Apply a batch of edits atomically. Each edit is an object with absolute offsets.
- Parameters:
  - edits: array of objects (required). Each item:
    - start: integer >= 0 (required)
    - end: integer >= 0 (required)
    - text: string (required)
- Example:
{"tool":"apply_edits","args":{"edits":[{"start":0,"end":0,"text":"% header\n"},{"start":10,"end":15,"text":"World"}]}}

## Absolute Offsets and Selection

- All offsets are absolute character indices into the current document string.
- Newlines are standard "\n" characters; offsets count every character.
- The bridge converts between absolute offsets and the editor’s internal line/column selection (`CodeLineSelection`).

## Using the Tool Console

1. Open the LaTeX editor and select a file.
2. Click the "Tool Console" button in the bottom status bar to expand it.
3. Paste a JSON tool call (see examples above).
4. Click "Run" to apply changes directly to the editor content.

## Extending Tools

To add a new tool:
1. Create a class implementing `Tool` in `lib/features/editor/application/tools/builtins/`.
2. Define `name`, `description`, `parameters` (JSON-schema-like map), and `run(args)`.
3. Register it where tools are assembled (e.g., in the Tool Console prototype or future orchestrator).

Example skeleton:
class MyTool implements Tool {
  final EditorActions editor;
  MyTool(this.editor);
  String get name => 'my_tool';
  String get description => 'What it does';
  Map<String, dynamic> get parameters => {"type":"object","properties":{}};
  Future<ToolResult> run(Map<String, dynamic> args) async {
    // Use editor.getDocument(), editor.replaceRange(...), etc.
    return OkResult(data: {"done": true});
  }
}

## Notes

- This layer is intentionally simple and provider-agnostic. It’s suitable for use by a future AI/MCP orchestrator without changes to editor internals.
- For now, use the Tool Console to validate flows without AI.



### get_document
- Description: Return full document content and length, or a clamped [start, end) slice when offsets are provided.
- Parameters:
  - start: integer >= 0 (optional)
  - end: integer >= 0 (optional)
- Examples:
`{"tool":"get_document","args":{}}`
`{"tool":"get_document","args":{"start":0,"end":2000}}`


### get_range
- Description: Return text for absolute [start, end).
- Parameters:
  - start: integer >= 0 (required)
  - end: integer >= 0 (required)
- Example:
`{"tool":"get_range","args":{"start":120,"end":260}}`


### get_lines
- Description: Return lines by 0-based inclusive range [startLine, endLine].
- Parameters:
  - startLine: integer >= 0 (required)
  - endLine: integer >= 0 (required)
- Example:
`{"tool":"get_lines","args":{"startLine":0,"endLine":20}}`


### get_selection
- Description: Return current selection metadata.
- Parameters: none
- Example:
`{"tool":"get_selection","args":{}}`


### get_cursor
- Description: Return current cursor {offset, line, column}.
- Parameters: none
- Example:
`{"tool":"get_cursor","args":{}}`


### get_context
- Description: Return a context window around a center offset.
- Parameters:
  - center: integer >= 0 (required)
  - before: integer >= 0 (optional, default 2000)
  - after: integer >= 0 (optional, default 2000)
- Example:
`{"tool":"get_context","args":{"center":1500,"before":500,"after":500}}`


### find
- Description: Find occurrences of a query; returns match ranges.
- Parameters:
  - query: string (required)
  - caseSensitive: boolean (optional, default false)
  - wholeWord: boolean (optional, default false)
  - regex: boolean (optional, default false)
  - limit: integer >= 1 (optional, default 200)
- Examples:
`{"tool":"find","args":{"query":"\\section{","caseSensitive":false}}`
`{"tool":"find","args":{"query":"label\\{fig:.*?\\}","regex":true,"limit":50}}`


Note: Line indices in tools are 0-based.