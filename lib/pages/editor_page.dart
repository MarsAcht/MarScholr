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

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.surface,
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
          elevation: 0,
          title: Text(
            widget.project.title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
          automaticallyImplyLeading: false,
          flexibleSpace: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back to Projects',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                if (_selectedDocument != null)
                  Expanded(
                    child: Text(
                      _selectedFileName ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Text(
                      'No file selected',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    appState.compilation.status == 'compiling'
                        ? 'Compiling...'
                        : appState.compilation.status == 'error'
                        ? 'Error'
                        : 'Ready',
                    style: TextStyle(
                      color:
                          appState.compilation.status == 'error'
                              ? Theme.of(context).colorScheme.error
                              : appState.compilation.status == 'compiling'
                              ? Theme.of(context).colorScheme.error
                              : Theme.of(context).colorScheme.primary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${appState.preview.page}/${appState.preview.totalPages}',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(appState.preview.zoom * 100).round()}%',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.save),
                  tooltip: 'Save',
                  onPressed: () async {
                    final currentContent = appState.editor.content;
                    if (appState.currentTexFile != null) {
                      await appState.updateCurrentFileContent(currentContent);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('File saved'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.play_arrow),
                  tooltip: 'Compile',
                  onPressed: () {
                    // TODO: 实现编译功能
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Compilation not implemented yet'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.settings),
                  tooltip: 'Settings',
                  onPressed: () {
                    // TODO: 设置
                  },
                ),
              ],
            ),
          ),
        ),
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
      ),
    );
  }
}
