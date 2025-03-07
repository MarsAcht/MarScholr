import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'models/app_state.dart';
import 'pages/home_page.dart';
import 'pages/menu_page.dart';
import 'pages/main_menu_page.dart';
import 'pages/file_tree_page.dart';
import 'pages/project_page.dart';
import 'components/layout/editor.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'widgets/file_explorer.dart';

// Ensure plugins are initialized before app starts
Future<void> main() async {
  // This is required to initialize Flutter binding before using platform channels
  WidgetsFlutterBinding.ensureInitialized();
  
  // Pre-warm path_provider to avoid MissingPluginException
  if (!kIsWeb) {
    try {
      await getApplicationDocumentsDirectory();
      print("Path provider initialized successfully");
    } catch (e) {
      print("Failed to initialize path_provider: $e");
    }
  } else {
    print("Running on web platform - file system access is limited");
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AppState(
        editor: EditorState(
          currentFile: '',
          content: '',
          cursor: CursorPosition(line: 0, column: 0),
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
        preview: PreviewState(
          zoom: 0.92,
          page: 1,
          totalPages: 26,
          loading: false,
        ),
        compilation: CompilationState(
          status: 'idle',
          errors: [],
        ),
      ),
      child: MaterialApp(
        title: 'LaTeX Editor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.getDarkTheme(),
        home: const HomePage(),
        routes: {
          '/home': (context) => const HomePage(),
          '/menu': (context) => const MenuPage(),
          '/main-menu': (context) => const MainMenuPage(),
          '/file-tree': (context) => const FileTreePage(),
          '/projects': (context) => const ProjectPage(),
          '/documents/edit': (context) => const DocumentPage(),
        },
      ),
    );
  }
}

class DocumentPage extends StatelessWidget {
  const DocumentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final document = appState.currentDocument;
    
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
                tooltip: 'Back',
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
              if (document != null && appState.currentTexFile != null)
                Expanded(
                  child: Text(
                    'File: ${appState.currentTexFile}',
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
                        ? AppColors.error
                        : appState.compilation.status == 'compiling'
                            ? AppColors.warning
                            : AppColors.success,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${appState.preview.page}/${appState.preview.totalPages}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(appState.preview.zoom * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              if (document != null)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.file_open),
                  tooltip: 'Open file',
                  onSelected: (fileName) async {
                    await appState.setCurrentDocument(document.id, texFile: fileName);
                  },
                  itemBuilder: (context) => document.files.map((file) {
                    return PopupMenuItem<String>(
                      value: file.name,
                      child: Text(file.name),
                    );
                  }).toList(),
                ),
              IconButton(
                icon: const Icon(Icons.save),
                tooltip: 'Save document',
                onPressed: () async {
                  // Save document
                  final currentContent = appState.editor.content;
                  if (appState.currentTexFile != null) {
                    await appState.updateCurrentFileContent(currentContent);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Document saved'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.settings),
                tooltip: 'Settings',
                onPressed: () {
                  // Show settings
                },
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: const Editor(),
            ),
          ],
        ),
      ),
    );
  }
}
