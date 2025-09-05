import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:app/features/chat/application/services/chat_service.dart';
import 'package:app/features/editor/application/tools/tool_registry.dart';
import 'package:app/features/editor/application/chat/tool_call_parser.dart';

/// Drives a simple tool-calling loop over a chat model without native function-calling.
///
/// Protocol:
/// - We seed ChatService with a system prompt describing tools and strict JSON rules.
/// - On each user request, we send the message. If the assistant responds with JSON
///   that parses as tool calls, we execute them via ToolCallParser + registry.
/// - We then append a TOOL_RESULTS message and ask the model to continue.
/// - We stop when the assistant returns a non-JSON natural language message or
///   a max number of tool rounds is reached.
class EditorToolOrchestrator {
  final ChatService chat;
  final ToolRegistry registry;
  final String systemPrompt;
  final int maxToolRounds;

  EditorToolOrchestrator({
    required this.chat,
    required this.registry,
    required this.systemPrompt,
    this.maxToolRounds = 4,
  });

  /// Initialize conversation with a fresh system prompt.
  void initialize() {
    chat.clearConversation();
    chat.addSystemMessage(systemPrompt);
  }

  /// Handle a user prompt. Returns a list of transcript entries with role/content.
  /// This is a simple synchronous loop using non-streaming messages for reliability.
  Future<List<Map<String, String>>> handleUserPrompt(String userPrompt) async {
    final transcript = <Map<String, String>>[];
    transcript.add({'role': 'user', 'content': userPrompt});

    // Initial request
    String assistantContent = (await chat.sendMessage(userPrompt)).trim();
    transcript.add({'role': 'assistant', 'content': assistantContent});

    for (int round = 0; round < maxToolRounds; round++) {
      // Extract a tool-call JSON segment anywhere in the assistant output
      final extracted = _extractFirstJson(assistantContent);
      if (extracted == null) {
        // Natural language final answer
        return transcript;
      }

      // Try to parse and execute tool calls
      try {
        final res = await ToolCallParser.run(extracted, registry);

        // Summarize results for the model
        final resultsSummary = jsonEncode({'results': res.results});

        // Record an informational line for UI
        transcript.add({'role': 'tool', 'content': resultsSummary});

        // Feed results back to the model as user content
        final toolResultBridge = 'TOOL_RESULTS: ' + resultsSummary;
        transcript.add({'role': 'user', 'content': toolResultBridge});
        assistantContent = (await chat.sendMessage(toolResultBridge)).trim();
        transcript.add({'role': 'assistant', 'content': assistantContent});
        continue; // Next round with updated assistantContent
      } catch (e) {
        // Not valid JSON or execution failed; treat as final natural language
        debugPrint('Orchestrator parse/exec error: $e');
        return transcript;
      }
    }

    // Safety stop
    transcript.add({
      'role': 'assistant',
      'content': 'Stopping after max tool rounds. You may refine your request.',
    });
    return transcript;
  }
}

/// Try to extract the first valid JSON object/array substring from arbitrary text.
/// Supports fenced blocks ```json ... ``` or inline text that mixes prose and JSON.
String? _extractFirstJson(String text) {
  final trimmed = text.trim();
  // 1) Fenced block ```json ... ```
  final fenceStart = RegExp(r"```\s*json\s*").firstMatch(trimmed);
  if (fenceStart != null) {
    final after = trimmed.substring(fenceStart.end);
    final fenceEnd = after.indexOf("```");
    final block = fenceEnd >= 0 ? after.substring(0, fenceEnd).trim() : after.trim();
    final ok = _tryDecode(block);
    if (ok != null) return ok;
  }
  // 2) Any JSON-looking segment
  for (int i = 0; i < trimmed.length; i++) {
    final ch = trimmed.codeUnitAt(i);
    if (ch == 123 /*{*/ || ch == 91 /*[*/ ) {
      final seg = _extractBracketed(trimmed, i);
      if (seg != null) {
        final ok = _tryDecode(seg);
        if (ok != null) return ok;
      }
    }
  }
  return null;
}

/// Validates JSON by decoding and re-encoding to normalize.
String? _tryDecode(String candidate) {
  try {
    final decoded = jsonDecode(candidate);
    // Only allow object or array roots
    if (decoded is Map || decoded is List) {
      return candidate;
    }
  } catch (_) {}
  return null;
}

/// Extract a bracketed JSON segment starting at index i (either { } or [ ]),
/// using a simple stack and quote-awareness.
String? _extractBracketed(String s, int start) {
  final open = s.codeUnitAt(start);
  final close = open == 123 ? 125 : 93; // } or ]
  int depth = 0;
  bool inString = false;
  bool escape = false;
  for (int i = start; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (inString) {
      if (escape) {
        escape = false;
      } else if (c == 92) { // \
        escape = true;
      } else if (c == 34) { // "
        inString = false;
      }
      continue;
    }
    if (c == 34) { // opening quote
      inString = true;
      continue;
    }
    if (c == open) depth++;
    if (c == close) {
      depth--;
      if (depth == 0) {
        return s.substring(start, i + 1);
      }
    }
  }
  return null;
}
