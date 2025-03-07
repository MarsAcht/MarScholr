import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../components/layout/editor.dart';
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
  
  @override
  void initState() {
    super.initState();
    // Schedule initialization after the build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initDocument();
    });
  }

  Future<void> _initDocument() async {
    // 如果项目有主文档，则尝试打开它
    if (widget.project.mainDocument != null) {
      final appState = Provider.of<AppState>(context, listen: false);
      await appState.setCurrentProject(widget.project);
      
      // 尝试查找项目中的主文档
      for (var doc in widget.project.documents) {
        if (doc.id == widget.project.mainDocument) {
          await _selectDocument(doc, doc.mainFile ?? doc.files.first.name);
          break;
        }
      }
    }
  }
  
  Future<void> _selectDocument(Document document, String fileName) async {
    final appState = Provider.of<AppState>(context, listen: false);
    await appState.setCurrentDocument(document.id, texFile: fileName);
    
    setState(() {
      _selectedDocument = document;
      _selectedFileName = fileName;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: null,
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
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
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
                    color: appState.compilation.status == 'error'
                        ? Colors.red
                        : appState.compilation.status == 'compiling'
                            ? Colors.orange
                            : Colors.green,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${appState.preview.page}/${appState.preview.totalPages}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(appState.preview.zoom * 100).round()}%',
                style: const TextStyle(
                  color: Colors.grey,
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
          FileSelector(
            project: widget.project,
            onFileSelected: _selectDocument,
          ),
          
          // 右侧编辑器和预览
          const Expanded(
            child: Editor(),
          ),
        ],
      ),
    );
  }
} 