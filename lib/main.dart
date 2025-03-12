import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'app_state.dart';
import 'theme/app_theme.dart';
import 'main_scaffold.dart';
import 'package:flutter/services.dart';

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
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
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
        theme: AppTheme.getTheme(),
        home: const MainScaffold(),
        routes: {},
      ),
    );
  }
}
