import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/app/app_state.dart';

import 'package:app/app/navigation/tab_container.dart';
import 'package:flutter/services.dart';

// Ensure plugins are initialized before app starts
Future<void> main() async {
  // This is required to initialize Flutter binding before using platform channels
  WidgetsFlutterBinding.ensureInitialized();

  // Pre-warm path_provider to avoid MissingPluginException
  if (!kIsWeb) {
    try {
      await getApplicationDocumentsDirectory();
      debugPrint("Path provider initialized successfully");
    } catch (e) {
      debugPrint("Failed to initialize path_provider: $e");
    }
  } else {
    debugPrint("Running on web platform - file system access is limited");
  }

  runApp(const MyApp());
}

// Widget to enforce minimum app dimensions
class MinimumSizeApp extends StatelessWidget {
  final Widget child;
  final double minWidth;

  const MinimumSizeApp({super.key, required this.child, required this.minWidth});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate available width and height
        final width = constraints.maxWidth;

        // If width is less than minimum, create scrollable view
        if (width < minWidth) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(width: minWidth, child: child),
          );
        }

        // Otherwise, render normally
        return child;
      },
    );
  }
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
      create:
          (context) => AppState(
            editor: EditorState(
              currentFile: '',
              content: '',
              timestamp: DateTime.now().millisecondsSinceEpoch,
            ),
            preview: PreviewState(
              zoom: 0.92,
              page: 1,
              totalPages: 26,
              loading: false,
            ),
            compilation: CompilationState(status: 'idle', errors: []),
          ),
      child: MaterialApp(
        title: 'Latex Editor',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.dark,
          ),
        ),
        builder: (context, child) {
          return MinimumSizeApp(minWidth: 1000, child: child!);
        },
        home: const TabContainer(),
        routes: {},
      ),
    );
  }
}
