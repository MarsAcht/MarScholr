import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../widgets/editor.dart';
import '../widgets/file_selector.dart';

class EditorPage extends StatefulWidget {
  final Project project;

  const EditorPage({super.key, required this.project});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  Document? _selectedDocument;
  String? _selectedFileName;
  // Default width for the file selector
  double _fileSelectorWidth = 250;

  @override
  void initState() {
    super.initState();
    // Set the current project without selecting a document
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppState>(context, listen: false);
      appState.setCurrentProject(widget.project);
    });
  }

  Future<void> _selectDocument(Document document, String fileName) async {
    debugPrint('Editor: Selecting document: ${document.id}, fileName: $fileName');
    final appState = Provider.of<AppState>(context, listen: false);
    await appState.setCurrentDocumentById(document.id, texFile: fileName);

    setState(() {
      _selectedDocument = document;
      _selectedFileName = fileName;
    });
    debugPrint('Editor: Document selection completed');
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      body: Row(
          children: [
            // 左侧文件选择器
            SizedBox(
              width: _fileSelectorWidth,
              child: FileSelector(
                project: widget.project,
                onFileSelected: _selectDocument,
              ),
            ),

            // Draggable divider
            GestureDetector(
              onHorizontalDragUpdate: (details) {
                setState(() {
                  // Update file selector width based on drag delta
                  _fileSelectorWidth += details.delta.dx;
                  // Constrain width to sensible range (150px - 400px)
                  _fileSelectorWidth = _fileSelectorWidth.clamp(150.0, 400.0);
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
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 右侧编辑器和预览
            Expanded(child: const Editor()),
          ],
        ),
    );
  }
}
