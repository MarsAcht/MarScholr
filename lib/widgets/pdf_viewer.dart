import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../theme/app_theme.dart';

class CustomPdfViewer extends StatefulWidget {
  final String pdfPath;

  const CustomPdfViewer({super.key, required this.pdfPath});

  @override
  State<CustomPdfViewer> createState() => _CustomPdfViewerState();
}

class _CustomPdfViewerState extends State<CustomPdfViewer> {
  double _zoomFactor = 1.0;
  final PdfViewerController _controller = PdfViewerController();

  @override
  void dispose() {
    // No need to dispose the controller as it doesn't have a dispose method
    super.dispose();
  }

  void _zoomIn() {
    final center = Offset(
      MediaQuery.of(context).size.width / 2,
      MediaQuery.of(context).size.height / 2,
    );
    _controller.zoomUp(zoomCenter: center);
    
    // Update the zoom factor display after a short delay to allow the zoom to complete
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _zoomFactor = _controller.currentZoom;
        });
      }
    });
  }

  void _zoomOut() {
    final center = Offset(
      MediaQuery.of(context).size.width / 2,
      MediaQuery.of(context).size.height / 2,
    );
    _controller.zoomDown(zoomCenter: center);
    
    // Update the zoom factor display after a short delay to allow the zoom to complete
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _zoomFactor = _controller.currentZoom;
        });
      }
    });
  }

  void _resetZoom() {
    // Instead of using zoomDown with loop parameter, we'll use the calcMatrixFitWidthForPage method
    // to fit the current page width to the viewer width
    
    // Get the current page number (default to 1 if not available)
    final currentPage = _controller.pageNumber ?? 1;
    
    // Calculate the matrix that fits the width of the current page to the view
    final fitWidthMatrix = _controller.calcMatrixFitWidthForPage(pageNumber: currentPage);
    
    if (fitWidthMatrix != null) {
      // Apply the matrix to the controller
      _controller.value = fitWidthMatrix;
      
      // Update the zoom factor display
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {
            _zoomFactor = _controller.currentZoom;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PdfViewer.asset(
          widget.pdfPath,
          controller: _controller,
          params: PdfViewerParams(
            enableTextSelection: true,
            // Listen for interaction end to update the zoom factor
            onInteractionEnd: (details) {
              if (mounted) {
                setState(() {
                  _zoomFactor = _controller.currentZoom;
                });
              }
            },
          ),
        ),
        // Zoom controls
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.darkSurface.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.darkSurface.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.zoom_in),
                  onPressed: _zoomIn,
                  tooltip: 'Zoom In',
                ),
                IconButton(
                  icon: const Icon(Icons.zoom_out),
                  onPressed: _zoomOut,
                  tooltip: 'Zoom Out',
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _resetZoom,
                  tooltip: 'Reset Zoom',
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '${(_zoomFactor * 100).toInt()}%',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
} 