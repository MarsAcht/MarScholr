import 'package:flutter/material.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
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
    WidgetsBinding.instance.addObserver(this);
    _loadContent();
  }

  @override
  void didUpdateWidget(MarkdownViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filePath != oldWidget.filePath ||
        widget.content != oldWidget.content) {
      _loadContent();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadContent() async {
    String content = '';

    if (widget.content != null) {
      content = widget.content!;
    } else if (widget.filePath != null) {
      try {
        final file = File(widget.filePath!);
        if (await file.exists()) {
          content = await file.readAsString();
        } else {
          content = '# File Not Found\n\nThe specified file could not be found.';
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

  String _formatZoomPercentage() {
    final percentage = (_textScaleFactor * 100);
    if ((percentage - percentage.round()).abs() < 0.05) {
      return '${percentage.round()}%';
    }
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
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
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
              borderRadius: BorderRadius.circular(context.radius.s),
            ),
          ),
          padding: EdgeInsets.all(context.spacing.m),
        ),
        Positioned(
          bottom: 16,
          right: 16,
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: context.alpha.a80),
              borderRadius: BorderRadius.circular(context.radius.m),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.surface.withValues(alpha: context.alpha.a10),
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
                    child: Text(_formatZoomPercentage()),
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
