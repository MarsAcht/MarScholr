import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io' show Platform;
import 'package:provider/provider.dart';
import '../app_state.dart' as app_models;
import '../theme/app_theme.dart';
import 'pdf_viewer.dart';

class Editor extends StatefulWidget {
  const Editor({super.key});

  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late TextEditingController _textController;
  // Default split ratio (0.5 means 50% editor, 50% PDF viewer)
  double _splitRatio = 0.4;
  // 跟踪内容是否已被修改但尚未保存
  bool _contentChanged = false;
  // Separate focus nodes for keyboard listener and text field
  final FocusNode _keyboardListenerFocusNode = FocusNode();
  final FocusNode _textFieldFocusNode = FocusNode();
  
  @override
  void initState() {
    super.initState();
    // Initialize with empty text, will be updated in didChangeDependencies
    _textController = TextEditingController();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = Provider.of<app_models.AppState>(context);
    
    // Make sure we have valid content before updating the controller
    if (_textController.text != appState.editor.content) {
      // Save cursor position before updating text
      final cursorPosition = _textController.selection.baseOffset;
      
      // Update text
      _textController.text = appState.editor.content;
      
      // Try to restore cursor position if possible
      if (cursorPosition > 0 && cursorPosition <= appState.editor.content.length) {
        _textController.selection = TextSelection.fromPosition(
          TextPosition(offset: cursorPosition)
        );
      } else {
        // Set cursor at the beginning if we can't restore position
        _textController.selection = const TextSelection.collapsed(offset: 0);
      }
      
      _contentChanged = false;
    }
  }
  
  @override
  void dispose() {
    _textController.dispose();
    _textFieldFocusNode.dispose();
    _keyboardListenerFocusNode.dispose();
    super.dispose();
  }

  // 处理保存文件操作
  Future<void> _saveFile() async {
    debugPrint('Save file function called');
    final appState = Provider.of<app_models.AppState>(context, listen: false);
    if (appState.currentTexFile != null) {
      debugPrint('Saving file: ${appState.currentTexFile}');
      final success = await appState.updateCurrentFileContent(_textController.text);
      if (success && mounted) {
        setState(() {
          _contentChanged = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File saved'),
            duration: Duration(seconds: 1),
          ),
        );
        debugPrint('File saved successfully');
      } else {
        debugPrint('Failed to save file');
      }
    } else {
      debugPrint('No file to save (currentTexFile is null)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<app_models.AppState>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Focus(
      focusNode: _keyboardListenerFocusNode,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (event is KeyDownEvent) {
          if ((Platform.isMacOS && 
               event.logicalKey == LogicalKeyboardKey.keyS &&
               HardwareKeyboard.instance.isMetaPressed) ||
              (!Platform.isMacOS && 
               event.logicalKey == LogicalKeyboardKey.keyS &&
               HardwareKeyboard.instance.isControlPressed)) {
            debugPrint('Command+S or Ctrl+S detected');
            _saveFile();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Column(
        children: [
          // Main editor/preview area
          Expanded(
            child: Row(
              children: [
                // Text editor section
                SizedBox(
                  width: screenWidth * _splitRatio,
                  child: Container(
                    color: AppTheme.editorBackground,
                    padding: const EdgeInsets.all(16.0),
                    child: appState.currentTexFile == null 
                      ? Center(
                          child: Text(
                            'No file selected. Please select a file from the sidebar.',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : TextField(
                          controller: _textController,
                          focusNode: _textFieldFocusNode,
                          style: const TextStyle(
                            color: AppTheme.text,
                            fontFamily: 'Courier New',
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: appState.currentTexFile == null ? 'No file selected' : 'Enter your LaTeX code here',
                            hintStyle: TextStyle(color: AppTheme.textDisabled),
                          ),
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          enabled: appState.currentTexFile != null,
                          onChanged: (value) {
                            // Update the editor state when text changes
                            final newEditor = appState.editor.copyWith(
                              content: value,
                              cursor: app_models.CursorPosition(
                                line: 0, // This is simplified, you'd need to calculate actual line/column
                                column: 0,
                              ),
                            );
                            appState.updateEditor(newEditor);
                            setState(() {
                              _contentChanged = true;
                            });
                          },
                        ),
                  ),
                ),
                
                // Draggable divider
                GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      // Update split ratio based on drag delta
                      _splitRatio += details.delta.dx / screenWidth;
                      // Constrain split ratio to sensible range (20% - 80%)
                      _splitRatio = _splitRatio.clamp(0.2, 0.8);
                    });
                  },
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeLeftRight,
                    child: Container(
                      width: 8,
                      color: AppTheme.editorDivider,
                      child: Center(
                        child: Container(
                          width: 2,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.text.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Preview section
                Expanded(
                  child: Container(
                    color: AppTheme.surfaceVariant,
                    child: const CustomPdfViewer(
                      pdfPath: 'assets/pdfs/example.pdf',
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Lower status bar
          Container(
            color: AppTheme.editorBackground.withValues(alpha: 0.2),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text(
                  appState.currentTexFile == null
                      ? 'No file selected'
                      : 'Line: ${appState.editor.cursor.line + 1}, Column: ${appState.editor.cursor.column + 1}',
                  style: TextStyle(
                    color: AppTheme.text.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                // Add an indicator to show if file has unsaved changes
                if (_contentChanged) 
                  Row(
                    children: [
                      Icon(Icons.data_saver_off, size: 18, color: AppTheme.warning,),
                      Text(
                        ' Modified',
                        style: TextStyle(
                          color: AppTheme.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                if (!_contentChanged)
                  Row(
                    children: [
                      Icon(Icons.data_saver_off, size: 18, color: AppTheme.success),
                      Text(
                        ' Saved',
                        style: TextStyle(
                          color: AppTheme.success,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                // const SizedBox(width: 8),
                // // Add a visible save button as an alternative to keyboard shortcut
                // IconButton(
                //   icon: const Icon(Icons.save, size: 18),
                //   tooltip: 'Save file (⌘S)',
                //   onPressed: appState.currentTexFile == null ? null : _saveFile,
                // ),
                // const SizedBox(width: 8),
                // Text(
                //   appState.currentTexFile ?? '',
                //   style: TextStyle(
                //     color: AppTheme.text.withValues(alpha: 0.7),
                //     fontSize: 12,
                //   ),
                // ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 