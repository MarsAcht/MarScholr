import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:app/app/app_state.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
import 'package:app/core/theme/marscholr_theme.dart';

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

    final marscholrTheme = MarscholrTheme.dark();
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
            seedColor: marscholrTheme.brand,
            brightness: Brightness.dark,
            primary: marscholrTheme.brand,
            onPrimary: marscholrTheme.brandForeground,
            secondary: marscholrTheme.accentBlue,
            onSecondary: const Color(0xFF000000),
            error: const Color(0xFFFF4757), // --destructive from dark theme
            onError: Colors.white,
            surface: const Color(0xFF0A0A0F), // --background from dark theme
            onBackground: Colors.white,
            // surface: const Color(0xFF141923), // --card from dark theme (without opacity)
            onSurface: Colors.white,

          ),
          extensions: <ThemeExtension<dynamic>>[
            const AppSpacing(xxs: 4, xs: 8, s: 12, m: 16, l: 24),
            const AppRadius(s: 4, m: 8, l: 10, xl: 12, xxl: 16),
            const AppSizes(
              headerHeight: 52,
              toolbarHeight: 56,
              controlHeight: 40,
              sidebarCollapsedWidth: 60,
              sidebarExpandedWidth: 180,
              iconXs: 14,
              iconS: 16,
              iconM: 18,
              iconL: 20,
              iconXl: 22,
            ),
            const AppDurations(fast: Duration(milliseconds: 200)),
            const AppAlpha(
              a05: 0.05,
              a10: 0.10,
              a20: 0.20,
              a30: 0.30,
              a40: 0.40,
              a50: 0.50,
              a60: 0.60,
              a70: 0.70,
              a80: 0.80,
            ),
          ],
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
