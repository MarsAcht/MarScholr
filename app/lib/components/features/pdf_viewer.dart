import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_state.dart';
import '../../theme/app_colors.dart';

class PdfViewer extends StatefulWidget {
  final String? pdfPath;
  
  const PdfViewer({
    super.key,
    this.pdfPath,
  });

  @override
  State<PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<PdfViewer> {
  int _totalPages = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    // In a real app, we would load the PDF file here
    // For this demo, we'll simulate loading
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      setState(() {
        _isLoading = false;
        _totalPages = 26; // Simulated total pages
      });
      
      // Update app state
      final appState = Provider.of<AppState>(context, listen: false);
      final newPreview = appState.preview.copyWith(
        loading: false,
        totalPages: _totalPages,
      );
      appState.updatePreview(newPreview);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    
    if (_isLoading || appState.preview.loading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      );
    }

    return _buildPlaceholder(appState);
  }

  Widget _buildPlaceholder(AppState appState) {
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.picture_as_pdf,
                size: 64,
                color: AppColors.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'PDF Preview',
                style: TextStyle(
                  color: AppColors.onSurface.withValues(alpha: 0.7),
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Page ${appState.preview.page}/${appState.preview.totalPages}',
                style: TextStyle(
                  color: AppColors.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
        _buildPageControls(appState),
      ],
    );
  }

  Widget _buildPageControls(AppState appState) {
    return Positioned(
      bottom: 16,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.navigate_before, color: AppColors.onSurface),
            onPressed: appState.preview.page > 1
                ? () {
                    final newPage = appState.preview.page - 1;
                    final newPreview = appState.preview.copyWith(page: newPage);
                    appState.updatePreview(newPreview);
                  }
                : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.overlay,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${appState.preview.page}/${appState.preview.totalPages}',
              style: const TextStyle(color: AppColors.onSurface),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.navigate_next, color: AppColors.onSurface),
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
    );
  }
} 