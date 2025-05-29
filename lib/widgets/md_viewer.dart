import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'dart:io';

class MarkdownViewer extends StatefulWidget {
  final String? filePath;
  final String? content;

  const MarkdownViewer({super.key, this.filePath, this.content})
    : assert(
        filePath != null || content != null,
        'Either filePath or content must be provided',
      );

  @override
  State<MarkdownViewer> createState() => _MarkdownViewerState();
}

class _MarkdownViewerState extends State<MarkdownViewer>
    with WidgetsBindingObserver {
  String? _markdownContent;
  double _textScaleFactor = 1.0;
  bool _isContentLoaded = false;

  @override
  void initState() {
    super.initState();

    // Register this object as an observer to detect app lifecycle changes
    WidgetsBinding.instance.addObserver(this);

    // Load content from file or directly from string
    _loadContent();
  }

  @override
  void didUpdateWidget(MarkdownViewer oldWidget) {
    super.didUpdateWidget(oldWidget);

    // If the file path or content changed, reload content
    if (widget.filePath != oldWidget.filePath ||
        widget.content != oldWidget.content) {
      _loadContent();
    }
  }

  @override
  void dispose() {
    // Unregister the observer
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadContent() async {
    String content = '';

    if (widget.content != null) {
      // Use provided content directly
      content = widget.content!;
    } else if (widget.filePath != null) {
      try {
        // Load content from file
        final file = File(widget.filePath!);
        if (await file.exists()) {
          content = await file.readAsString();
        } else {
          content =
              '# File Not Found\n\nThe specified file could not be found.';
        }
      } catch (e) {
        content = '# Error Loading File\n\n$e';
      }
    }

    if (mounted) {
      setState(() {
        _markdownContent = content;
        _isContentLoaded = true;
      });
    }
  }

  void _zoomIn() {
    setState(() {
      _textScaleFactor = (_textScaleFactor * 1.25).clamp(0.5, 3.0);
    });
  }

  void _zoomOut() {
    setState(() {
      _textScaleFactor = (_textScaleFactor / 1.25).clamp(0.5, 3.0);
    });
  }

  void _resetZoom() {
    setState(() {
      _textScaleFactor = 1.0;
    });
  }

  // Format zoom percentage with 1 decimal place
  String _formatZoomPercentage() {
    final percentage = (_textScaleFactor * 100);
    // If it's close to a whole number, show without decimals
    if ((percentage - percentage.round()).abs() < 0.05) {
      return '${percentage.round()}%';
    }
    // Otherwise show with 1 decimal place
    return '${percentage.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    if (!_isContentLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_markdownContent == null || _markdownContent!.isEmpty) {
      return Center(
        child: Text(
          'No content to display',
          style: TextStyle(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      );
    }

    return Stack(
      children: [
        Markdown(
          data: _markdownContent!,
          selectable: true,
          styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
            textScaleFactor: _textScaleFactor,
            h1: TextStyle(
              fontSize: 24 * _textScaleFactor,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            h2: TextStyle(
              fontSize: 20 * _textScaleFactor,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            h3: TextStyle(
              fontSize: 18 * _textScaleFactor,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            p: TextStyle(
              fontSize: 16 * _textScaleFactor,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            code: TextStyle(
              backgroundColor: Theme.of(context).colorScheme.surface,
              fontFamily: 'monospace',
              fontSize: 14 * _textScaleFactor,
            ),
            codeblockDecoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          padding: const EdgeInsets.all(16),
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
                  onPressed: _zoomIn,
                  tooltip: 'Zoom In',
                ),
                SizedBox(
                  width: 48,
                  child: Center(
                    child: Text(
                      _formatZoomPercentage(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.zoom_out),
                  onPressed: _zoomOut,
                  tooltip: 'Zoom Out',
                ),
                IconButton(
                  icon: const Icon(Icons.fit_screen),
                  onPressed: _resetZoom,
                  tooltip: 'Reset Zoom',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
