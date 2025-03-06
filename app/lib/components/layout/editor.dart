import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_state.dart';
import '../features/code_editor.dart';

class Editor extends StatelessWidget {
  const Editor({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Container(
      color: const Color(0xFF1E1E1E),
      child: Column(
        children: [
          _buildEditorToolbar(context, appState),
          Expanded(
            child: appState.isVisualEditor
                ? _buildVisualEditor()
                : CodeEditorWidget(
                    initialText: appState.editor.content,
                    onTextChanged: (content) {
                      final newEditor = appState.editor.copyWith(
                        content: content,
                      );
                      appState.updateEditor(newEditor);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorToolbar(BuildContext context, AppState appState) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFF2A2E34),
      child: Row(
        children: [
          _buildEditorToggle(context, appState),
          const SizedBox(width: 16),
          _buildFormatButtons(),
          const Spacer(),
          _buildSearchButton(),
        ],
      ),
    );
  }

  Widget _buildEditorToggle(BuildContext context, AppState appState) {
    return ToggleButtons(
      borderRadius: BorderRadius.circular(4),
      selectedColor: Colors.white,
      fillColor: const Color(0xFF4CAF50),
      color: const Color(0xFF808080),
      constraints: const BoxConstraints(minWidth: 100, minHeight: 30),
      isSelected: [!appState.isVisualEditor, appState.isVisualEditor],
      onPressed: (index) {
        if ((index == 0 && appState.isVisualEditor) ||
            (index == 1 && !appState.isVisualEditor)) {
          appState.toggleEditorMode();
        }
      },
      children: const [
        Text('Code Editor'),
        Text('Visual Editor'),
      ],
    );
  }

  Widget _buildFormatButtons() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.format_bold, color: Colors.white, size: 18),
          onPressed: () {},
          tooltip: 'Bold',
        ),
        IconButton(
          icon: const Icon(Icons.format_italic, color: Colors.white, size: 18),
          onPressed: () {},
          tooltip: 'Italic',
        ),
      ],
    );
  }

  Widget _buildSearchButton() {
    return IconButton(
      icon: const Icon(Icons.search, color: Colors.white),
      onPressed: () {},
      tooltip: 'Search',
    );
  }

  Widget _buildVisualEditor() {
    // Placeholder for visual editor
    return const Center(
      child: Text(
        'Visual Editor Mode',
        style: TextStyle(color: Color.fromARGB(255, 255, 255, 255), fontSize: 18),
      ),
    );
  }
} 