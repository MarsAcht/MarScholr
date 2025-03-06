import 'package:flutter/material.dart';
import 'package:flutter/services.dart' hide TextSelection;
import 'package:flutter/material.dart' as material;

class CodeEditorWidget extends StatefulWidget {
  final String initialText;
  final Function(String) onTextChanged;

  const CodeEditorWidget({
    super.key,
    required this.initialText,
    required this.onTextChanged,
  });

  @override
  State<CodeEditorWidget> createState() => _CodeEditorWidgetState();
}

class _CodeEditorWidgetState extends State<CodeEditorWidget> {
  late LatexSyntaxHighlighter _textController;
  late FocusNode _focusNode;
  late ScrollController _editorScrollController;
  late ScrollController _lineNumbersScrollController;
  List<String> _lines = [];

  // Define editor colors
  final Color _editorBackgroundColor = const Color(0xFF1E1E1E); // Dark background
  final Color _lineNumbersBackgroundColor = const Color(0xFF2D2D2D); // Slightly lighter background for line numbers
  final Color _defaultTextColor = Colors.white; // White text for contrast
  final Color _lineNumberColor = Colors.grey.shade400; // Light grey for line numbers

  @override
  void initState() {
    super.initState();
    _textController = LatexSyntaxHighlighter()..text = widget.initialText;
    _focusNode = FocusNode();
    _editorScrollController = ScrollController();
    _lineNumbersScrollController = ScrollController();
    _lines = _textController.text.split('\n');

    // Set up listeners
    _textController.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _editorScrollController.addListener(_syncLineNumbersScroll);
  }

  @override
  void didUpdateWidget(CodeEditorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Update the text controller when the initialText prop changes
    if (widget.initialText != oldWidget.initialText && 
        widget.initialText != _textController.text) {
      _textController.text = widget.initialText;
      setState(() {
        _lines = _textController.text.split('\n');
      });
    }
  }

  void _syncLineNumbersScroll() {
    if (_lineNumbersScrollController.hasClients && _editorScrollController.hasClients) {
      _lineNumbersScrollController.jumpTo(_editorScrollController.offset);
    }
  }

  void _onFocusChanged() {
    // We keep this method for future use even if we don't currently use the focus state
  }

  void _onTextChanged() {
    widget.onTextChanged(_textController.text);
    setState(() {
      _lines = _textController.text.split('\n');
    });
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.tab) {
        // Insert tab (2 spaces) at cursor position
        final currentText = _textController.text;
        final selection = _textController.selection;
        final newText = currentText.replaceRange(
          selection.start, 
          selection.end, 
          '  '
        );
        
        _textController.value = _textController.value.copyWith(
          text: newText,
          selection: material.TextSelection.collapsed(
            offset: selection.baseOffset + 2,
          ),
        );
        
        // Prevent default tab behavior
        return;
      }
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _editorScrollController.removeListener(_syncLineNumbersScroll);
    
    _textController.dispose();
    _focusNode.dispose();
    _editorScrollController.dispose();
    _lineNumbersScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: _editorBackgroundColor,
          border: Border.all(color: Colors.grey.shade800),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Line numbers
            Container(
              width: 50,
              color: _lineNumbersBackgroundColor,
              child: ListView.builder(
                controller: _lineNumbersScrollController,
                itemCount: _lines.isNotEmpty ? _lines.length : 1,
                itemBuilder: (context, index) {
                  return SizedBox(
                    height: 20.0,
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: _lineNumberColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Text editor
            Expanded(
              child: KeyboardListener(
                focusNode: _focusNode,
                onKeyEvent: _handleKeyEvent,
                child: TextField(
                  controller: _textController,
                  scrollController: _editorScrollController,
                  maxLines: null,
                  expands: true,
                  keyboardType: TextInputType.multiline,
                  style: TextStyle(
                    fontFamily: 'Courier New',
                    fontSize: 14,
                    color: _defaultTextColor,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(8),
                  ),
                  cursorColor: Colors.white70, // Visible cursor
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LatexSyntaxHighlighter extends TextEditingController {
  // Define patterns for syntax highlighting with colors that work on dark background
  final Map<RegExp, TextStyle> _patterns = {
    RegExp(r'\\[a-zA-Z]+'): const TextStyle(
      color: Color(0xFF569CD6), // Bright blue for commands
      fontWeight: FontWeight.bold,
    ),
    RegExp(r'\$.*?\$'): const TextStyle(
      color: Color(0xFFB5CEA8), // Light green for math
    ),
    RegExp(r'\{.*?\}'): const TextStyle(
      color: Color(0xFFD7BA7D), // Gold for braces content
    ),
  };

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // Ensure default text style has white color for dark background
    style = style?.copyWith(color: Colors.white) ?? const TextStyle(color: Colors.white);
    
    final List<TextSpan> children = [];
    final String text = this.text;
    
    // Implement basic syntax highlighting using _patterns
    int currentIndex = 0;
    
    // Process the text to apply highlighting based on patterns
    while (currentIndex < text.length) {
      // Find the next match from any pattern
      Match? nextMatch;
      RegExp? matchedPattern;
      int matchIndex = text.length;
      
      // Find the earliest match among all patterns
      for (final pattern in _patterns.keys) {
        final matches = pattern.allMatches(text, currentIndex);
        if (matches.isNotEmpty) {
          final match = matches.first;
          if (match.start < matchIndex) {
            matchIndex = match.start;
            nextMatch = match;
            matchedPattern = pattern;
          }
        }
      }
      
      // Add non-matching text with default style
      if (matchIndex > currentIndex) {
        children.add(TextSpan(
          text: text.substring(currentIndex, matchIndex),
          style: style,
        ));
        currentIndex = matchIndex;
      }
      
      // Add matching text with pattern style
      if (nextMatch != null && matchedPattern != null) {
        children.add(TextSpan(
          text: text.substring(nextMatch.start, nextMatch.end),
          style: style.merge(_patterns[matchedPattern]!),
        ));
        currentIndex = nextMatch.end;
      } else {
        // No more matches, add the rest of the text
        if (currentIndex < text.length) {
          children.add(TextSpan(
            text: text.substring(currentIndex),
            style: style,
          ));
        }
        break;
      }
    }
    
    // If no matches were found, just return the text with default style
    if (children.isEmpty && text.isNotEmpty) {
      children.add(TextSpan(text: text, style: style));
    }
    
    return TextSpan(style: style, children: children);
  }
} 