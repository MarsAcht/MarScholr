import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
import 'package:app/features/chat/application/services/chat_service.dart';
import 'package:app/features/editor/application/bridge/editor_actions.dart';
import 'package:app/features/editor/application/tools/tool_registry.dart';
import 'package:app/features/editor/application/tools/builtins/replace_selection_tool.dart';
import 'package:app/features/editor/application/tools/builtins/replace_range_tool.dart';
import 'package:app/features/editor/application/tools/builtins/insert_at_cursor_tool.dart';
import 'package:app/features/editor/application/tools/builtins/apply_edits_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_document_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_range_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_lines_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_selection_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_cursor_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_context_tool.dart';
import 'package:app/features/editor/application/tools/builtins/find_tool.dart';
import 'package:app/features/editor/application/chat/editor_tool_orchestrator.dart';

class EditorAiPanel extends StatefulWidget {
  const EditorAiPanel({super.key});

  @override
  State<EditorAiPanel> createState() => _EditorAiPanelState();
}

class _EditorAiPanelState extends State<EditorAiPanel> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _busy = false;
  ChatService? _chat;
  EditorToolOrchestrator? _orchestrator;
  late final List<_Msg> _messages = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initOrchestrator());
  }

  void _initOrchestrator() {
    final actions = Provider.of<EditorActions?>(context, listen: false);
    if (actions == null) return;

    final registry = ToolRegistry()
      ..register(ReplaceSelectionTool(actions))
      ..register(ReplaceRangeTool(actions))
      ..register(InsertAtCursorTool(actions))
      ..register(ApplyEditsTool(actions))
      ..register(GetDocumentTool(actions))
      ..register(GetRangeTool(actions))
      ..register(GetLinesTool(actions))
      ..register(GetSelectionTool(actions))
      ..register(GetCursorTool(actions))
      ..register(GetContextTool(actions))
      ..register(FindTool(actions));

    final schemas = registry.listSchemas();
    final schemaStr = const JsonEncoder.withIndent('  ').convert(schemas);

    final system = [
      'You are an assistant embedded in a LaTeX editor.',
      'You can inspect and modify the current document via TOOLS.',
      'When using tools, reply with ONLY raw JSON (no prose, no code fences).',
      'The JSON must be either a single object {"tool": string, "args": object} or an array of such objects. Example: {"tool":"get_selection","args":{}}',
      'Do not include any natural language when you intend to call tools.',
      'After tools run, you will receive a user message starting with "TOOL_RESULTS:" and a JSON payload of results. If further tool use is needed, again reply with JSON only. Otherwise, give your final natural-language answer.',
      'Editing pattern example: to rewrite selection → call get_selection → craft revised text → call replace_selection with the new text.',
      'Available tools (name, parameters):',
      schemaStr,
    ].join('\n');

    _chat = ChatService();
    _orchestrator = EditorToolOrchestrator(
      chat: _chat!,
      registry: registry,
      systemPrompt: system,
    );
    _orchestrator!.initialize();
  }

  void _append(String role, String content) {
    setState(() {
      _messages.add(_Msg(role: role, content: content));
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    if (!_scroll.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    if (_busy) return;
    final text = _input.text.trim();
    if (text.isEmpty) return;

    setState(() => _busy = true);
    _input.clear();

    try {
      if (_orchestrator == null) _initOrchestrator();
      final transcript = await _orchestrator!.handleUserPrompt(text);
      // Replace entire message list for this turn with transcript
      for (final t in transcript) {
        _append(t['role']!, t['content']!);
      }
    } catch (e) {
      _append('assistant', 'Error: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: context.spacing.xs),
      padding: EdgeInsets.all(context.spacing.s),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: context.alpha.a30),
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(context.radius.m),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_toy, size: 18),
              SizedBox(width: context.spacing.xs),
              Text('AI Assistant (tool-calling)', style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              if (_busy)
                Text('Running...', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          SizedBox(height: context.spacing.xs),
          Container(
            constraints: const BoxConstraints(maxHeight: 240),
            padding: EdgeInsets.all(context.spacing.xs),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(context.radius.s),
            ),
            child: ListView.builder(
              controller: _scroll,
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final m = _messages[i];
                final isUser = m.role == 'user';
                final isTool = m.role == 'tool';
                return Container(
                  margin: EdgeInsets.only(bottom: context.spacing.xs),
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    padding: EdgeInsets.all(context.spacing.xs),
                    decoration: BoxDecoration(
                      color: isTool
                          ? Theme.of(context).colorScheme.secondaryContainer
                          : isUser
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(context.radius.s),
                    ),
                    child: SelectableText(
                      m.content,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: context.spacing.xs),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Ask AI to inspect/modify your selection...'
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              SizedBox(width: context.spacing.xs),
              ElevatedButton.icon(
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.send),
                label: const Text('Send'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Msg {
  final String role;
  final String content;
  _Msg({required this.role, required this.content});
}
