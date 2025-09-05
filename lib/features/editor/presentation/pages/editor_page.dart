import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/editor/application/state/project_editor_state.dart';
import 'package:app/features/editor/presentation/widgets/editor.dart';
import 'package:app/features/editor/application/bridge/editor_actions.dart';
import 'package:app/features/editor/presentation/widgets/editor_state_adapter.dart';
import 'package:app/features/editor/presentation/widgets/file_selector.dart';
import 'package:app/core/theme/app_theme_extensions.dart';

class EditorPage extends StatefulWidget {
  final Project project;

  const EditorPage({super.key, required this.project});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late ProjectEditorState _editorState;
  late EditorStateAdapter _stateAdapter;
  // Default width for the file selector
  double _fileSelectorWidth = 250;

  @override
  void initState() {
    super.initState();
    // Create isolated state for this editor instance
    _editorState = ProjectEditorState(
      project: widget.project,
      projectId: widget.project.id,
    );
    // Create adapter to make ProjectEditorState compatible with Editor widget
    _stateAdapter = EditorStateAdapter(_editorState);
    debugPrint('EditorPage: Created isolated state for project ${widget.project.id}');
  }

  @override
  void dispose() {
    _stateAdapter.dispose();
    _editorState.dispose();
    super.dispose();
  }

  Future<void> _selectDocument(Document document, String fileName) async {
    debugPrint('Editor: Selecting document: ${document.id}, fileName: $fileName');
    await _editorState.setCurrentDocument(document, fileName);
    debugPrint('Editor: Document selection completed for project ${widget.project.id}');
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<EditorStateAdapter>.value(
      value: _stateAdapter,
      child: Scaffold(
        body: Row(
          children: [
            // Left side file selector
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
                      height: context.sizes.controlHeight,
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: context.alpha.a80),
                        borderRadius: BorderRadius.circular(context.radius.s),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Right side editor and preview
            Expanded(
              child: ChangeNotifierProvider<EditorActions>(
                create: (_) => EditorActions(),
                child: const Editor(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
