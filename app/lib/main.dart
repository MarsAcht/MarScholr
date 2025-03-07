import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/app_state.dart';
import 'pages/home_page.dart';
import 'pages/menu_page.dart';
import 'pages/history_page.dart';
import 'pages/main_menu_page.dart';
import 'pages/file_tree_page.dart';
import 'components/layout/editor.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';

void main() {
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
          '/history': (context) => const HistoryPage(),
          '/main-menu': (context) => const MainMenuPage(),
          '/file-tree': (context) => const FileTreePage(),
          '/documents': (context) => const DocumentPage(),
        },
      ),
    );
  }
}

class DocumentPage extends StatelessWidget {
  const DocumentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Editor'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: () {
              // Save document
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Show settings
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Editor(),
            ),
            _buildStatusBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Container(
      height: 24,
      color: AppColors.surfaceDark,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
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
          const Spacer(),
          Text(
            '${appState.preview.page}/${appState.preview.totalPages}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${(appState.preview.zoom * 100).round()}%',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
