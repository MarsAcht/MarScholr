import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../widgets/file_explorer.dart';

class FileTreePage extends StatelessWidget {
  const FileTreePage({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Project Files'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // Navigate to editor
              if (appState.currentDocument != null) {
                Navigator.pushNamed(context, '/documents/edit');
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (appState.currentDocument != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Project: ${appState.currentDocument!.title}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          const Expanded(
            child: FileExplorer(),
          ),
        ],
      ),
    );
  }
} 