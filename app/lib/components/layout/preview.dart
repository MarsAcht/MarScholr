import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_state.dart';

class Preview extends StatelessWidget {
  const Preview({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    return Container(
      color: const Color(0xFF2A2E34),
      child: Column(
        children: [
          _buildPreviewToolbar(context, appState),
          Expanded(
            child: _buildPdfPreview(context, appState),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewToolbar(BuildContext context, AppState appState) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFF1E1E1E),
      child: Row(
        children: [
          _buildCompileButton(context, appState),
          const Spacer(),
          _buildZoomControls(context, appState),
        ],
      ),
    );
  }

  Widget _buildCompileButton(BuildContext context, AppState appState) {
    return PopupMenuButton<String>(
      onSelected: (value) {
        // Handle compilation options
        final newCompilation = CompilationState(
          status: 'compiling',
          errors: [],
        );
        appState.updateCompilation(newCompilation);
        
        // Simulate compilation completion after delay
        Future.delayed(const Duration(seconds: 2), () {
          final completedCompilation = CompilationState(
            status: 'idle',
            errors: [],
          );
          appState.updateCompilation(completedCompilation);
        });
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'quick',
          child: Text('Quick Compile'),
        ),
        const PopupMenuItem(
          value: 'full',
          child: Text('Full Compile'),
        ),
        const PopupMenuItem(
          value: 'clean',
          child: Text('Clean and Compile'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF4CAF50),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: const [
            Text(
              'Compile',
              style: TextStyle(color: Colors.white),
            ),
            SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildZoomControls(BuildContext context, AppState appState) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.zoom_out, color: Colors.white, size: 18),
          onPressed: () {
            final newZoom = (appState.preview.zoom - 0.1).clamp(0.5, 2.0);
            final newPreview = appState.preview.copyWith(zoom: newZoom);
            appState.updatePreview(newPreview);
          },
          tooltip: 'Zoom Out',
        ),
        Text(
          '${(appState.preview.zoom * 100).round()}%',
          style: const TextStyle(color: Colors.white),
        ),
        IconButton(
          icon: const Icon(Icons.zoom_in, color: Colors.white, size: 18),
          onPressed: () {
            final newZoom = (appState.preview.zoom + 0.1).clamp(0.5, 2.0);
            final newPreview = appState.preview.copyWith(zoom: newZoom);
            appState.updatePreview(newPreview);
          },
          tooltip: 'Zoom In',
        ),
      ],
    );
  }

  Widget _buildPdfPreview(BuildContext context, AppState appState) {
    if (appState.compilation.status == 'compiling') {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
        ),
      );
    }
    
    // In a real app, this would use the actual PDF file path
    // For this demo, we'll show a placeholder
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.picture_as_pdf,
                size: 64,
                color: Colors.white.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'PDF Preview',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Page ${appState.preview.page}/${appState.preview.totalPages}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 16,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.navigate_before, color: Colors.white),
                onPressed: appState.preview.page > 1
                    ? () {
                        final newPage = appState.preview.page - 1;
                        final newPreview = appState.preview.copyWith(page: newPage);
                        appState.updatePreview(newPreview);
                      }
                    : null,
              ),
              Text(
                '${appState.preview.page}/${appState.preview.totalPages}',
                style: const TextStyle(color: Colors.white),
              ),
              IconButton(
                icon: const Icon(Icons.navigate_next, color: Colors.white),
                onPressed: appState.preview.page < appState.preview.totalPages
                    ? () {
                        final newPage = appState.preview.page + 1;
                        final newPreview = appState.preview.copyWith(page: newPage);
                        appState.updatePreview(newPreview);
                      }
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
} 