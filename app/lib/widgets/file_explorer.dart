import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';

/// A simple widget that displays a list of files in the current document
class FileExplorer extends StatelessWidget {
  const FileExplorer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final document = appState.currentDocument;
    
    if (document == null) {
      return const Center(
        child: Text('No document selected'),
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Files',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: document.files.length,
            itemBuilder: (context, index) {
              final file = document.files[index];
              final isSelected = appState.currentTexFile == file.name;
              
              return ListTile(
                title: Text(file.name),
                selected: isSelected,
                selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
                onTap: () {
                  // Open file
                  appState.setCurrentDocument(document.id, texFile: file.name);
                },
                trailing: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'reload',
                      child: Text('Reload'),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'reload') {
                      // Reload file content
                      appState.setCurrentDocument(document.id, texFile: file.name);
                    }
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
} 