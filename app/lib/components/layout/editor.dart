import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_state.dart';
import '../../theme/app_colors.dart';
import '../features/pdf_viewer.dart';

class Editor extends StatefulWidget {
  const Editor({super.key});

  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late TextEditingController _textController;
  // Default split ratio (0.5 means 50% editor, 50% PDF viewer)
  double _splitRatio = 0.5;
  
  @override
  void initState() {
    super.initState();
    // Initialize with empty text, will be updated in didChangeDependencies
    _textController = TextEditingController();
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = Provider.of<AppState>(context);
    
    // Update controller if content changed externally
    if (_textController.text != appState.editor.content) {
      _textController.text = appState.editor.content;
    }
  }
  
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Row(
      children: [
        // Text editor section
        SizedBox(
          width: screenWidth * _splitRatio,
          child: Container(
            color: AppColors.editorBackground,
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _textController,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Courier New',
                fontSize: 14,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Enter your LaTeX code here',
                hintStyle: TextStyle(color: Colors.grey),
              ),
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (value) {
                // Update the editor state when text changes
                final newEditor = appState.editor.copyWith(
                  content: value,
                  cursor: CursorPosition(
                    line: 0, // This is simplified, you'd need to calculate actual line/column
                    column: 0,
                  ),
                );
                appState.updateEditor(newEditor);
              },
            ),
          ),
        ),
        
        // Draggable divider
        GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() {
              // Update split ratio based on drag, keeping it within reasonable bounds
              _splitRatio += details.delta.dx / screenWidth;
              // Clamp the ratio to ensure both panels remain visible
              _splitRatio = _splitRatio.clamp(0.2, 0.8);
            });
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            child: Container(
              width: 8,
              color: AppColors.surfaceLight,
              child: Center(
                child: Container(
                  width: 2,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ),
          ),
        ),
        
        // PDF viewer section
        SizedBox(
          width: screenWidth * (1 - _splitRatio) - 8, // Subtract divider width
          child: const PdfViewer(),
        ),
      ],
    );
  }
} 