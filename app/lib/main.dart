import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/app_state.dart';
import 'pages/home_page.dart';
import 'pages/menu_page.dart';
import 'pages/review_page.dart';
import 'pages/history_page.dart';
import 'pages/submit_page.dart';
import 'pages/chat_page.dart';
import 'pages/share_page.dart';
import 'pages/main_menu_page.dart';
import 'pages/file_tree_page.dart';
import 'components/layout/sidebar.dart';
import 'components/layout/editor.dart';
import 'components/layout/preview.dart';
import 'components/layout/toolbar.dart';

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
          currentFile: 'main.tex',
          content: '\\documentclass{article}\n\\begin{document}\n\\title{LaTeX Editor Demo}\n\\author{Flutter App}\n\\maketitle\n\nThis is a sample LaTeX document.\n\n\\end{document}',
          cursor: CursorPosition(line: 0, column: 0),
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
        theme: ThemeData(
          colorScheme: ColorScheme.dark(
            surface: const Color(0xFF2A2E34),
            primary: const Color(0xFF4CAF50),
            secondary: Colors.white,
            onSurface: Colors.white,
          ),
          useMaterial3: true,
        ),
        home: const HomePage(),
        routes: {
          '/home': (context) => const HomePage(),
          '/menu': (context) => const MenuPage(),
          '/review': (context) => const ReviewPage(),
          '/history': (context) => const HistoryPage(),
          '/submit': (context) => const SubmitPage(),
          '/chat': (context) => const ChatPage(),
          '/share': (context) => const SharePage(),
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
      body: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.of(context).pop();
                },
                tooltip: 'Back',
              ),
              const Expanded(child: Toolbar()),
            ],
          ),
          Expanded(
            child: Row(
              children: [
                const Sidebar(width: 250),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: const [
                            Expanded(
                              flex: 4,
                              child: Editor(),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: Color(0xFF1E1E1E),
                            ),
                            Expanded(
                              flex: 6,
                              child: Preview(),
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBar(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Container(
      height: 24,
      color: const Color(0xFF1E1E1E),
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
                  ? Colors.red
                  : appState.compilation.status == 'compiling'
                      ? Colors.orange
                      : Colors.green,
              fontSize: 12,
            ),
          ),
          const Spacer(),
          Text(
            '${appState.preview.page}/${appState.preview.totalPages}',
            style: const TextStyle(
              color: Color(0xFF808080),
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${(appState.preview.zoom * 100).round()}%',
            style: const TextStyle(
              color: Color(0xFF808080),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
