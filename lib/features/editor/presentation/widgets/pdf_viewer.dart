import 'package:flutter/material.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
import 'package:pdfrx/pdfrx.dart';

class CustomPdfViewer extends StatefulWidget {
  final String? pdfPath;

  const CustomPdfViewer({super.key, required this.pdfPath});

  @override
  State<CustomPdfViewer> createState() => _CustomPdfViewerState();
}

class _CustomPdfViewerState extends State<CustomPdfViewer>
    with WidgetsBindingObserver {
  double _zoomFactor = 1.0;
  final PdfViewerController _controller = PdfViewerController();
  bool _isFitToWidth = false;
  bool _isDocumentLoaded = false;
  Size? _lastScreenSize;
  final _zoomDelay = const Duration(milliseconds: 250);

  static const double _maxZoomThreshold = 5.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.pdfPath != null) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) {
          _checkIfDocumentLoaded();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant CustomPdfViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pdfPath != widget.pdfPath) {
      if (widget.pdfPath == null) {
        setState(() {
          _isDocumentLoaded = false;
          _lastScreenSize = null;
        });
      } else {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _checkIfDocumentLoaded();
        });
      }
    }
  }

  @override
  void didChangeMetrics() {
    if (!mounted || !_isDocumentLoaded) return;
    final newSize = MediaQuery.of(context).size;
    if (_lastScreenSize != null &&
        (_lastScreenSize!.width != newSize.width ||
            _lastScreenSize!.height != newSize.height)) {
      _lastScreenSize = newSize;
      if (_isFitToWidth) {
        Future.delayed(_zoomDelay, () {
          _resetZoom();
        });
      } else {
        Future.delayed(_zoomDelay, () {
          _updateZoomFactor();
        });
      }
    }
    _lastScreenSize ??= newSize;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _checkIfDocumentLoaded() {
    if (!mounted || widget.pdfPath == null) return;
    try {
      if (_controller.pageCount > 0) {
        setState(() {
          _isDocumentLoaded = true;
          _lastScreenSize = MediaQuery.of(context).size;
          _updateZoomFactor();
        });
      } else {
        Future.delayed(_zoomDelay, () {
          if (mounted) {
            _checkIfDocumentLoaded();
          }
        });
      }
    } catch (e) {
      // Avoid noisy logs; retry a bit slower
      Future.delayed(_zoomDelay, () {
        if (mounted) {
          _checkIfDocumentLoaded();
        }
      });
    }
  }

  void _updateZoomFactor() {
    if (mounted && _isDocumentLoaded) {
      try {
        final zoom = _controller.currentZoom;
        if (zoom > 0) {
          setState(() {
            _zoomFactor = zoom;
          });
        }
      } catch (e) {
        debugPrint('Error updating zoom factor: $e');
      }
    }
  }

  void _zoomIn() {
    if (!_isDocumentLoaded) return;
    try {
      final currentZoom = _controller.currentZoom;
      if (currentZoom >= _maxZoomThreshold) {
        return;
      }
      final newZoom = currentZoom * 1.25;
      final finalZoom = newZoom > _maxZoomThreshold ? _maxZoomThreshold : newZoom;
      final matrix = Matrix4.identity().scaled(finalZoom / currentZoom);
      final newValue = _controller.value.multiplied(matrix);
      _controller.value = newValue;
      Future.delayed(_zoomDelay, () {
        _updateZoomFactor();
        setState(() {
          _isFitToWidth = false;
        });
      });
    } catch (e) {
      debugPrint('Error during zoom in: $e');
    }
  }

  void _zoomOut() {
    if (!_isDocumentLoaded) return;
    try {
      final currentZoom = _controller.currentZoom;
      final minZoomThreshold = _controller.minScale;
      if (currentZoom <= minZoomThreshold) {
        return;
      }
      final newZoom = currentZoom / 1.25;
      final finalZoom = newZoom < minZoomThreshold ? minZoomThreshold : newZoom;
      final matrix = Matrix4.identity().scaled(finalZoom / currentZoom);
      final newValue = _controller.value.multiplied(matrix);
      _controller.value = newValue;
      Future.delayed(_zoomDelay, () {
        _updateZoomFactor();
        setState(() {
          _isFitToWidth = false;
        });
      });
    } catch (e) {
      debugPrint('Error during zoom out: $e');
    }
  }

  void _resetZoom() {
    if (!_isDocumentLoaded) return;
    try {
      final current = _controller.value;
      final matrix = Matrix4.identity().scaled(1 / _controller.currentZoom);
      _controller.value = current.multiplied(matrix);
      Future.delayed(_zoomDelay, () {
        _updateZoomFactor();
        setState(() {
          _isFitToWidth = true;
        });
      });
    } catch (e) {
      debugPrint('Error during reset zoom: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: context.sizes.toolbarHeight - 12,
          padding: EdgeInsets.symmetric(horizontal: context.spacing.xs),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: context.alpha.a10),
            border: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: context.alpha.a30), width: 1),
            ),
          ),
          child: Row(
            children: [
              Tooltip(
                message: 'Zoom out',
                child: IconButton(
                  icon: const Icon(Icons.zoom_out),
                  onPressed: _zoomOut,
                  iconSize: context.sizes.iconL,
                ),
              ),
              Tooltip(
                message: 'Zoom in',
                child: IconButton(
                  icon: const Icon(Icons.zoom_in),
                  onPressed: _zoomIn,
                  iconSize: context.sizes.iconL,
                ),
              ),
              SizedBox(width: context.spacing.xs),
              Container(
                padding: EdgeInsets.symmetric(horizontal: context.spacing.xs, vertical: context.spacing.xxs),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: context.alpha.a30),
                  borderRadius: BorderRadius.circular(context.radius.m),
                  border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: context.alpha.a30)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, size: context.sizes.iconS),
                    const SizedBox(width: 6),
                    Text('${(_zoomFactor * 100).toStringAsFixed(0)}%'),
                  ],
                ),
              ),
              const Spacer(),
              Tooltip(
                message: 'Fit to width',
                child: IconButton(
                  icon: const Icon(Icons.fit_screen),
                  onPressed: _resetZoom,
                  iconSize: context.sizes.iconL,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: widget.pdfPath == null
              ? const Center(child: Text('No PDF to display'))
              : PdfViewer.file(
                  widget.pdfPath!.split('?').first,
                  controller: _controller,
                ),
        ),
      ],
    );
  }
}
