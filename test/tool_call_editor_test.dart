import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:app/app/app_state.dart' as app_models;
import 'package:app/features/editor/presentation/widgets/editor.dart';
import 'package:app/features/editor/application/bridge/editor_actions.dart';

void main() {
  testWidgets('Tool calling: replace_range updates editor content', (tester) async {
    // Build a minimal AppState with initial content
    final appState = app_models.AppState(
      editor: app_models.EditorState(currentFile: 'test.tex', content: 'Hello World'),
      preview: app_models.PreviewState(zoom: 1.0, page: 1, totalPages: 1, loading: false),
      compilation: app_models.CompilationState(status: 'idle', errors: []),
      currentTexFile: 'test.tex',
    );

    // Provide AppState and EditorActions to the Editor widget
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<app_models.AppState>.value(value: appState),
          ChangeNotifierProvider<EditorActions>(create: (_) => EditorActions()),
        ],
        child: const MaterialApp(home: Scaffold(body: Editor())),
      ),
    );

    // Let post-frame callbacks register controller
    await tester.pumpAndSettle();

    // Open Tool Console
    expect(find.text('Tool Console'), findsOneWidget);
    await tester.tap(find.text('Tool Console'));
    await tester.pumpAndSettle();

    // Enter tool JSON to replace first 5 chars with 'Hi'
    final inputFinder = find.byType(TextField).first;
    await tester.enterText(inputFinder, '{"tool":"replace_range","args":{"start":0,"end":5,"text":"Hi"}}');
    await tester.pump();

    // Run
    await tester.tap(find.widgetWithText(ElevatedButton, 'Run'));
    await tester.pumpAndSettle();

    // Verify content via EditorActions bridge
    final context = tester.element(find.byType(Editor));
    final actions = Provider.of<EditorActions>(context, listen: false);
    final doc = actions.getDocument();
    expect(doc['content'], 'Hi World');
  });
}

