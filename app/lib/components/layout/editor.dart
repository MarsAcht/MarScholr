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
  bool _contentChanged = false;
  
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
      _contentChanged = false;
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
    
    return Column(
      children: [
        // File info and actions bar
        if (appState.currentDocument != null && appState.currentTexFile != null)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Editing: ${appState.currentTexFile}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_contentChanged)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      '• Modified',
                      style: TextStyle(
                        color: Colors.amber,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.save),
                  tooltip: 'Save',
                  onPressed: () async {
                    await appState.updateCurrentFileContent(_textController.text);
                    setState(() {
                      _contentChanged = false;
                    });
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('File saved'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        
        // Main editor/preview area
        Expanded(
          child: Row(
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
                    color: Theme.of(context).dividerColor,
                    child: Center(
                      child: Container(
                        width: 2,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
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
                  color: Colors.grey[200],
                  child: Center(
                    child: Text('PDF Preview (Not implemented)'),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Status bar
        Container(
          color: Theme.of(context).colorScheme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Text(
                'Line: ${appState.editor.cursor.line + 1}, Column: ${appState.editor.cursor.column + 1}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                appState.compilation.status.toUpperCase(),
                style: TextStyle(
                  color: appState.compilation.status == 'error'
                      ? Colors.red
                      : Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
} 