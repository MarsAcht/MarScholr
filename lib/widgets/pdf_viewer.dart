import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

class CustomPdfViewer extends StatefulWidget {
  final String? pdfPath;

  const CustomPdfViewer({super.key, required this.pdfPath});

  @override
  State<CustomPdfViewer> createState() => _CustomPdfViewerState();
}

class _CustomPdfViewerState extends State<CustomPdfViewer>
    with WidgetsBindingObserver {
  // Zoom threshold constants

  double _zoomFactor = 1.0;
  final PdfViewerController _controller = PdfViewerController();
  bool _isFitToWidth = false; // Track if the view is currently fit to width
  bool _isDocumentLoaded = false;
  Size? _lastScreenSize;
  double? _lastAvailableWidth;
  final _zoomDelay = const Duration(milliseconds: 10);

  static const double _maxZoomThreshold = 5.0;

  @override
  void initState() {
    super.initState();

    // Register this object as an observer to detect app lifecycle changes
    WidgetsBinding.instance.addObserver(this);

    // Check if document is loaded after a reasonable delay
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _checkIfDocumentLoaded();
      }
    });
  }

  @override
  void didChangeMetrics() {
    // This is called when screen metrics change (including window resize)
    if (!mounted || !_isDocumentLoaded) return;

    // Get current screen size
    final newSize = MediaQuery.of(context).size;

    // Only handle if size actually changed
    if (_lastScreenSize != null &&
        (_lastScreenSize!.width != newSize.width ||
            _lastScreenSize!.height != newSize.height)) {
      // Update stored size
      _lastScreenSize = newSize;

      // If we're in fit-to-width mode, we need to refit
      if (_isFitToWidth) {
        // Wait a bit for the viewer to adjust
        Future.delayed(_zoomDelay, () {
          _resetZoom();
        });
      } else {
        // Just update zoom factor
        Future.delayed(_zoomDelay, () {
          _updateZoomFactor();
        });
      }
    } else if (_lastScreenSize == null) {
      _lastScreenSize = newSize;
    }
  }

  @override
  void dispose() {
    // Unregister the observer
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _checkIfDocumentLoaded() {
    // Consider document loaded if we can access pageCount
    try {
      if (_controller.pageCount != null && _controller.pageCount > 0) {
        setState(() {
          _isDocumentLoaded = true;
          // Store initial screen size
          _lastScreenSize = MediaQuery.of(context).size;
          _updateZoomFactor();
        });
      } else {
        // Try again after a short delay if not loaded yet
        Future.delayed(_zoomDelay, () {
          if (mounted) {
            _checkIfDocumentLoaded();
          }
        });
      }
    } catch (e) {
      // If error, try again after a short delay
      Future.delayed(_zoomDelay, () {
        if (mounted) {
          _checkIfDocumentLoaded();
        }
      });
    }
  }

  void _updateZoomFactor() {
    // Only attempt to get the zoom factor if document is loaded
    if (mounted && _isDocumentLoaded) {
      try {
        // Use a safer approach to get the zoom
        final zoom = _controller.currentZoom;
        if (zoom != null && zoom > 0) {
          setState(() {
            _zoomFactor = zoom;
          });
        }
      } catch (e) {
        // Silently handle any errors accessing the controller
      }
    }
  }

  void _zoomIn() {
    if (!_isDocumentLoaded) return;

    try {
      // Get current zoom factor
      final currentZoom = _controller.currentZoom;

      // Check if we're already at or above the maximum zoom threshold
      if (currentZoom >= _maxZoomThreshold) {
        // We're already at maximum zoom, don't zoom in further
        return;
      }

      // Calculate new zoom factor (increase by 25%)
      final newZoom = currentZoom * 1.25; // Increase by 25%

      // Ensure we don't go above the maximum threshold
      final finalZoom =
          newZoom > _maxZoomThreshold ? _maxZoomThreshold : newZoom;

      // Create a scaled matrix for the new zoom level
      final matrix = Matrix4.identity().scaled(finalZoom / currentZoom);

      // Apply the matrix to the current value
      final newValue = _controller.value.multiplied(matrix);
      _controller.value = newValue;

      // Update the zoom factor display after a short delay to allow the zoom to complete
      Future.delayed(_zoomDelay, () {
        _updateZoomFactor();
        setState(() {
          _isFitToWidth = false; // No longer fit to width after manual zoom
        });
      });
    } catch (e) {
      // Silently handle errors
    }
  }

  void _zoomOut() {
    if (!_isDocumentLoaded) return;

    try {
      // Get current zoom factor
      final currentZoom = _controller.currentZoom;
      final minZoomThreshold = _controller.minScale;

      // Check if we're already at or below the minimum zoom threshold
      if (currentZoom <= minZoomThreshold) {
        // We're already at minimum zoom, don't zoom out further
        return;
      }

      // Calculate new zoom factor (decrease by 20% which is equivalent to dividing by 1.25)
      final newZoom = currentZoom / 1.25; // Decrease by 20%

      // Ensure we don't go below the minimum threshold
      final finalZoom = newZoom < minZoomThreshold ? minZoomThreshold : newZoom;

      // Create a scaled matrix for the new zoom level
      final matrix = Matrix4.identity().scaled(finalZoom / currentZoom);

      // Apply the matrix to the current value
      final newValue = _controller.value.multiplied(matrix);
      _controller.value = newValue;

      // Update the zoom factor display after a short delay to allow the zoom to complete
      Future.delayed(_zoomDelay, () {
        _updateZoomFactor();
        setState(() {
          _isFitToWidth = false; // No longer fit to width after manual zoom
        });
      });
    } catch (e) {
      // Silently handle errors
    }
  }

  void _resetZoom() {
    if (!_isDocumentLoaded) return;

    try {
      // Get the current page number (default to 1 if not available)
      final currentPage = _controller.pageNumber ?? 1;

      // Calculate the matrix that fits the width of the current page to the view
      final fitWidthMatrix = _controller.calcMatrixFitWidthForPage(
        pageNumber: currentPage,
      );

      if (fitWidthMatrix != null) {
        // Apply the matrix to the controller
        _controller.value = fitWidthMatrix;

        // Update the zoom factor display immediately to avoid flickering
        Future.delayed(_zoomDelay, () {
          _updateZoomFactor();
          setState(() {
            _isFitToWidth = true; // Mark as fit to width
          });
        });
      }
    } catch (e) {
      // Silently handle any errors trying to fit to width
    }
  }

  // Format zoom percentage with 1 decimal place - used in UI
  String _formatZoomPercentage() {
    if (_zoomFactor <= 0) return '100%'; // Avoid division by zero

    double percentage = (_zoomFactor * 100);
    // If it's a whole number, don't show decimal places
    if (percentage % 1 == 0) {
      return '${percentage.round()}%';
    }
    // Otherwise show with 1 decimal place
    return '${percentage.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    // Display placeholder if no PDF path is available
    if (widget.pdfPath == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.picture_as_pdf_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No PDF Available',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Save and compile your document',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    // Use LayoutBuilder to detect available width changes
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;

        // Check if availableWidth has changed significantly
        if (_isDocumentLoaded &&
            (_lastAvailableWidth == null ||
                (_lastAvailableWidth! - availableWidth).abs() > 1.0)) {
          // Update the stored width
          _lastAvailableWidth = availableWidth;

          // Wait a bit for the viewer to adjust after resize
          Future.delayed(_zoomDelay, () {
            // If in fit to width mode, adjust the zoom
            if (_isFitToWidth) {
              _resetZoom();
            }
          });
        }

        return Stack(
          children: [
            Builder(
              builder: (context) {
                // Extract the base path without query parameters
                final pdfPath = widget.pdfPath!.split('?').first;
                final isAsset = pdfPath.startsWith('assets');
                return isAsset
                    ? PdfViewer.asset(
                      pdfPath,
                      controller: _controller,
                      params: const PdfViewerParams(enableTextSelection: true),
                    )
                    : PdfViewer.file(
                      pdfPath,
                      controller: _controller,
                      params: const PdfViewerParams(enableTextSelection: true),
                    );
              },
            ),
            // Zoom controls
            Positioned(
              bottom: 16,
              right: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surface.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(
                        context,
                      ).colorScheme.surface.withValues(alpha: 0.1),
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
                      onPressed: _isDocumentLoaded ? _zoomIn : null,
                      tooltip: 'Zoom In',
                    ),
                    IconButton(
                      icon: const Icon(Icons.zoom_out),
                      onPressed: _isDocumentLoaded ? _zoomOut : null,
                      tooltip: 'Zoom Out',
                    ),
                    IconButton(
                      icon:
                          _isFitToWidth
                              ? Icon(
                                Icons.fit_screen,
                                color: Theme.of(context).colorScheme.primary,
                              )
                              : const Icon(Icons.fit_screen),
                      onPressed: _isDocumentLoaded ? _resetZoom : null,
                      tooltip: 'Fit to Width',
                    ),
                    // Display zoom percentage
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(_formatZoomPercentage()),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
