import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io' show Platform;
import 'dart:io' as io;
import 'package:provider/provider.dart';
import 'package:path/path.dart' as path;
import 'package:app/app/app_state.dart' as app_models;
import 'editor_state_adapter.dart';
import 'pdf_viewer.dart';
import 'md_viewer.dart';
import 'package:re_editor/re_editor.dart';
import 'package:re_highlight/languages/latex.dart';
import 'package:re_highlight/styles/atom-one-light.dart';
import 'package:app/features/editor/application/services/pdf_compilation_service.dart';
import 'package:app/core/theme/app_theme_extensions.dart';
import 'package:app/features/editor/application/bridge/editor_actions.dart';
import 'package:app/features/projects/domain/models/recent_activity.dart';
import 'package:app/features/editor/application/tools/tool_registry.dart';
import 'package:app/features/editor/application/tools/builtins/replace_selection_tool.dart';
import 'package:app/features/editor/application/tools/builtins/replace_range_tool.dart';
import 'package:app/features/editor/application/tools/builtins/insert_at_cursor_tool.dart';
import 'package:app/features/editor/application/tools/builtins/apply_edits_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_document_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_range_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_lines_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_selection_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_cursor_tool.dart';
import 'package:app/features/editor/application/tools/builtins/get_context_tool.dart';
import 'package:app/features/editor/application/tools/builtins/find_tool.dart';
import 'package:app/features/editor/application/chat/tool_call_parser.dart';
import 'package:app/features/editor/presentation/widgets/editor_ai_panel.dart';

class Editor extends StatefulWidget {
  const Editor({super.key});

  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late CodeLineEditingController _textController;
  // Default split ratio (0.5 means 50% editor, 50% PDF viewer)
  double _splitRatio = 0.4;
  // Track if content has been modified but not saved
  bool _contentChanged = false;
  // Keep track of the last saved content to detect actual changes
  String _lastSavedContent = '';
  // Separate focus nodes for keyboard listener and text field
  final FocusNode _keyboardListenerFocusNode = FocusNode();
  final FocusNode _textFieldFocusNode = FocusNode();
  // Scroll controllers for the code editor
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  // Value notifier to trigger PDF refresh
  final ValueNotifier<int> _pdfRefreshTrigger = ValueNotifier<int>(0);
  // PDF compilation service
  final PdfCompilationService _compilationService = PdfCompilationService();
  // Path to the currently displayed PDF
  String? _currentPdfPath;
  // Compilation status
  bool _isCompiling = false;
  // Tool-calling: console visibility
  final ValueNotifier<bool> _showToolConsole = ValueNotifier<bool>(false);
  // AI Assistant panel visibility
  final ValueNotifier<bool> _showAiPanel = ValueNotifier<bool>(false);

  // Find functionality variables
  bool _showFindBar = false;
  final TextEditingController _findController = TextEditingController();
  final FocusNode _findFocusNode = FocusNode();
  List<CodeLineRange> _findResults = [];
  int _currentFindIndex = -1;
  bool _caseSensitiveSearch = false;
  bool _wholeWordSearch = false;

  /// Get the appropriate state (EditorStateAdapter for isolated projects, AppState for global)
  dynamic _getState(BuildContext context) {
    try {
      // Try to get EditorStateAdapter first (for isolated project editors)
      return Provider.of<EditorStateAdapter>(context, listen: false);
    } catch (e) {
      // Fall back to global AppState
      return Provider.of<app_models.AppState>(context, listen: false);
    }
  }

  /// Get the appropriate state for listening to changes
  dynamic _getListenableState(BuildContext context) {
    try {
      // Try to get EditorStateAdapter first (for isolated project editors)
      return Provider.of<EditorStateAdapter>(context);
    } catch (e) {
      // Fall back to global AppState
      return Provider.of<app_models.AppState>(context);
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize with empty text, will be updated in didChangeDependencies
    _textController = CodeLineEditingController();

    // Register controller with EditorActions after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final actions = Provider.of<EditorActions?>(context, listen: false);
        actions?.registerController(_textController);
      } catch (_) {}
    });

    // Set up keyboard bindings when the widget is first built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Register a shortcut for Cmd+S (macOS) or Ctrl+S (others)
      ServicesBinding.instance.keyboard.addHandler(_handleKeyboardShortcut);

      // Request focus for this editor when it's first built
      _textFieldFocusNode.requestFocus();
    });

    // Add listener to find controller to update search results as user types
    _findController.addListener(() {
      _findText(_findController.text);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = _getListenableState(context);

    // Make sure we have valid content before updating the controller
    if (_textController.text != appState.editor.content) {
      // Use Future.microtask to avoid updating during build phase
      Future.microtask(() {
        // Update text without triggering onChanged
        _textController.text = appState.editor.content;

        // Update the last saved content to match the current content
        _lastSavedContent = appState.editor.content;

        // Clear the undo history to prevent undo operations from affecting previous files
        _textController.clearHistory();

        // Reset content changed flag
        setState(() {
          _contentChanged = false;
        });
        // Try to load previously compiled PDF for this project/file if any
        _tryLoadExistingPdf();
      });
    }
  }

  Future<void> _tryLoadExistingPdf() async {
    final state = _getState(context);
    try {
      final projectPath = state.currentProject?.id;
      final currentDocPath = state.currentDocument?.id;
      if (projectPath == null) return;

      late final String candidatePdfPath;
      if (currentDocPath != null) {
        final dir = path.dirname(currentDocPath);
        final base = path.basenameWithoutExtension(currentDocPath);
        candidatePdfPath = path.join(dir, '$base.pdf');
      } else {
        final mainPdf = path.join(projectPath, 'main.pdf');
        candidatePdfPath = mainPdf;
      }

      final file = io.File(candidatePdfPath);
      if (await file.exists()) {
        setState(() {
          _currentPdfPath =
              '$candidatePdfPath?t=${DateTime.now().millisecondsSinceEpoch}';
        });
      }
    } catch (e) {
      debugPrint('PDF preload check error: $e');
    }
  }

  @override
  void dispose() {
    // Unregister
    try {
      final actions = Provider.of<EditorActions?>(context, listen: false);
      actions?.unregisterController(_textController);
    } catch (_) {}
    _textController.dispose();
    _textFieldFocusNode.dispose();
    _keyboardListenerFocusNode.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    // Dispose of the PDF refresh trigger
    _pdfRefreshTrigger.dispose();
    // Remove listener before disposing the controller
    _findController.removeListener(() {
      _findText(_findController.text);
    });
    _findController.dispose();
    _findFocusNode.dispose();
    // Remove our keyboard handler when widget is disposed
    ServicesBinding.instance.keyboard.removeHandler(_handleKeyboardShortcut);
    super.dispose();
  }

  // Global keyboard shortcut handler for save
  bool _handleKeyboardShortcut(KeyEvent event) {
    // Only handle keyboard shortcuts if this editor widget is currently active
    if (!mounted) {
      return false;
    }

    // Simple but effective check: only handle shortcuts if this editor has focus
    // or if no specific widget has focus (meaning the tab is active but user hasn't clicked into the editor yet)
    if (!_textFieldFocusNode.hasFocus &&
        FocusManager.instance.primaryFocus != null &&
        FocusManager.instance.primaryFocus != _textFieldFocusNode) {
      return false; // Another specific widget has focus, don't interfere
    }

    if (event is KeyDownEvent) {
      // Save shortcut (Cmd+S or Ctrl+S)
      if (event.logicalKey == LogicalKeyboardKey.keyS &&
          ((Platform.isMacOS && HardwareKeyboard.instance.isMetaPressed) ||
              (!Platform.isMacOS &&
                  HardwareKeyboard.instance.isControlPressed))) {
        debugPrint('Save shortcut detected');
        _saveFile();
        return true; // Return true to indicate we've handled this key
      }

      // Find shortcut (Cmd+F or Ctrl+F)
      if (event.logicalKey == LogicalKeyboardKey.keyF &&
          ((Platform.isMacOS && HardwareKeyboard.instance.isMetaPressed) ||
              (!Platform.isMacOS &&
                  HardwareKeyboard.instance.isControlPressed))) {
        debugPrint('Find shortcut detected');
        setState(() {
          _showFindBar = true;
          // Schedule focus on find input box
          Future.microtask(() => _findFocusNode.requestFocus());
        });
        return true;
      }

      // Find next (F3)
      if (event.logicalKey == LogicalKeyboardKey.f3) {
        if (_findResults.isNotEmpty) {
          _findNext();
          return true;
        }
      }

      // Find previous (Shift+F3)
      if (event.logicalKey == LogicalKeyboardKey.f3 &&
          HardwareKeyboard.instance.isShiftPressed) {
        if (_findResults.isNotEmpty) {
          _findPrevious();
          return true;
        }
      }

      // Close find bar (Escape)
      if (event.logicalKey == LogicalKeyboardKey.escape && _showFindBar) {
        setState(() {
          _showFindBar = false;
          _clearFindResults();
        });
        return true;
      }
    }
    return false; // Let other handlers process this key
  }

  // SAVE FILE FUNCTION
  Future<void> _saveFile() async {
    debugPrint('Save file function called');
    final appState = _getState(context);
    // Check if we have a current document to save
    if (appState.currentDocument != null) {
      final fileName =
          appState.currentTexFile ??
          path.basename(appState.currentDocument!.id);
      final filePath = appState.currentDocument!.id;
      final projectPath = appState.currentProject?.id ?? path.dirname(filePath);

      debugPrint('Saving file: $fileName');
      final success = await appState.updateCurrentFileContent(
        _textController.text,
      );

      if (success && mounted) {
        // Update the last saved content
        _lastSavedContent = _textController.text;
        setState(() {
          _contentChanged = false;
          _isCompiling = true; // Set compiling state to show loading indicator

          // Add recent activity for saving file
          try {
            final appState = Provider.of<app_models.AppState>(
              context,
              listen: false,
            );
            final currentProject = appState.currentProject;
            final currentFile = appState.currentTexFile;

            if (currentProject != null && currentFile != null) {
              final activity = RecentActivity(
                "Document",
                currentProject.id,
                "Save",
                currentFile,
                DateTime.now(),
              );
              appState.recentActivityService.addRecentActivity(activity);
            }
          } catch (e) {
            debugPrint('Error adding save activity: \$e');
          }
        });

        // Show saving notification
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File saved - Compiling PDF...'),
            duration: Duration(seconds: 1),
          ),
        );

        // Compile the PDF
        try {
          final result = await _compilationService.compile(
            projectPath: projectPath,
            texFilePath: filePath,
            content: _textController.text,
          );

          if (mounted) {
            setState(() {
              _isCompiling = false;
            });

            if (result.success && result.pdfPath != null) {
              // Update the current PDF path with cache-busting timestamp
              _currentPdfPath = '${result.pdfPath}';

              // Add recent activity for compiling document
              try {
                final appState = Provider.of<app_models.AppState>(
                  context,
                  listen: false,
                );
                final currentProject = appState.currentProject;
                final currentFile = appState.currentTexFile;

                if (currentProject != null && currentFile != null) {
                  final activity = RecentActivity(
                    "Document",
                    currentProject.title,
                    "Compile",
                    currentFile,
                    DateTime.now(),
                  );
                  await appState.recentActivityService.addRecentActivity(
                    activity,
                  );
                }
              } catch (e) {
                debugPrint('Error adding compile activity: \$e');
              }

              // Force PDF viewer to refresh
              _pdfRefreshTrigger.value += 1;
              debugPrint(
                'PDF compiled and refreshed: ${_pdfRefreshTrigger.value}',
              );

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PDF compiled successfully'),
                  duration: Duration(seconds: 2),
                ),
              );
            } else {
              // Show error message
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Compilation failed: ${result.errorMessage}'),
                  backgroundColor: Theme.of(context).colorScheme.error,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          }
        } catch (e) {
          if (mounted) {
            setState(() {
              _isCompiling = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error during compilation: $e'),
                backgroundColor: Theme.of(context).colorScheme.error,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } else {
        debugPrint('Failed to save file');
      }
    } else {
      debugPrint('No document to save (currentDocument is null)');
    }
  }

  // Find text in the editor
  void _findText(String query) {
    if (query.isEmpty) {
      setState(() {
        _findResults = [];
        _currentFindIndex = -1;
      });
      return;
    }

    final text = _textController.text;
    final List<CodeLineRange> results = [];

    // Handle case sensitivity
    String searchText = text;
    String searchQuery = query;
    if (!_caseSensitiveSearch) {
      searchText = text.toLowerCase();
      searchQuery = query.toLowerCase();
    }

    // Simple search implementation
    int startIndex = 0;
    while (true) {
      int foundIndex;
      if (_wholeWordSearch) {
        // Whole word search using regex
        final regExp = RegExp(
          _caseSensitiveSearch ? '\\b$query\\b' : '\\b$query\\b',
          caseSensitive: _caseSensitiveSearch,
        );
        final match = regExp.stringMatch(searchText.substring(startIndex));
        foundIndex = match != null ? searchText.indexOf(match, startIndex) : -1;
      } else {
        // Normal search
        foundIndex = searchText.indexOf(searchQuery, startIndex);
      }

      if (foundIndex == -1) break;

      // Calculate line and column for the matched text
      final beforeText = text.substring(0, foundIndex);
      final lineBreaks = '\n'.allMatches(beforeText).length;
      final lastNewlineIndex = beforeText.lastIndexOf('\n');
      final column =
          lastNewlineIndex == -1
              ? foundIndex
              : foundIndex - lastNewlineIndex - 1;

      // In CodeLineRange, index is the line number, and start/end are character offsets
      results.add(
        CodeLineRange(
          index: lineBreaks,
          start: column,
          end: column + query.length,
        ),
      );

      // Move to next position
      startIndex = foundIndex + query.length;
    }

    setState(() {
      _findResults = results;
      _currentFindIndex = results.isNotEmpty ? 0 : -1;
      if (_currentFindIndex >= 0) {
        _scrollToCurrentResult();
      }
    });
  }

  // Clear search results
  void _clearFindResults() {
    setState(() {
      _findResults = [];
      _currentFindIndex = -1;
    });
  }

  // Find next occurrence
  void _findNext() {
    if (_findResults.isEmpty) return;

    setState(() {
      _currentFindIndex = (_currentFindIndex + 1) % _findResults.length;
      _scrollToCurrentResult();
    });
  }

  // Find previous occurrence
  void _findPrevious() {
    if (_findResults.isEmpty) return;

    setState(() {
      _currentFindIndex =
          (_currentFindIndex - 1 + _findResults.length) % _findResults.length;
      _scrollToCurrentResult();
    });
  }

  // Scroll to the current search result
  void _scrollToCurrentResult() {
    if (_currentFindIndex < 0 || _currentFindIndex >= _findResults.length) {
      return;
    }

    final result = _findResults[_currentFindIndex];

    // Use the text controller to set selection using CodeLineSelection
    _textController.selection = CodeLineSelection(
      baseIndex: result.index,
      baseOffset: result.start,
      extentIndex: result.index,
      extentOffset: result.end,
    );

    // Make the selection visible using a CodeLinePosition
    final position = CodeLinePosition(
      index: result.index,
      offset: result.start,
    );
    _textController.makePositionVisible(position);
  }

  // Build the appropriate preview content based on file type
  Widget _buildPreviewContent(dynamic appState) {
    if (appState.currentTexFile == null) {
      return Center(
        child: Text(
          'No file selected for preview.',
          style: TextStyle(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    final fileName = appState.currentTexFile!;
    final fileExtension = path.extension(fileName).toLowerCase();

    // If it's a markdown file, use the markdown viewer
    if (fileExtension == '.md') {
      return MarkdownViewer(
        filePath: appState.currentDocument?.id,
        content: appState.editor.content,
      );
    } else {
      // For PDF files or any other file type, default to PDF viewer
      return ValueListenableBuilder<int>(
        valueListenable: _pdfRefreshTrigger,
        builder: (context, refreshCount, child) {
          // Show loading indicator if compiling
          if (_isCompiling) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  SizedBox(height: context.spacing.m),
                  Text(
                    'Compiling PDF...',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface.withValues(
                        alpha: context.alpha.a70,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Use a key based on the refresh count to force rebuild
          return CustomPdfViewer(
            key: ValueKey('pdf_viewer_$refreshCount'),
            pdfPath: _currentPdfPath,
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = _getListenableState(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Column(
      children: [
        // Main editor/preview area
        Expanded(
          child: Row(
            children: [
              // Text editor section
              SizedBox(
                width: screenWidth * _splitRatio,
                child: Container(
                  color: Theme.of(context).colorScheme.surface,
                  padding: EdgeInsets.all(0.0),
                  child:
                      appState.currentTexFile == null
                          ? Center(
                            child: Text(
                              'No file selected.',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface
                                    .withValues(alpha: context.alpha.a70),
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          )
                          : Column(
                            children: [
                              // Find bar (shown conditionally within the code editor section)
                              if (_showFindBar)
                                FindBar(
                                  controller: _findController,
                                  focusNode: _findFocusNode,
                                  caseSensitive: _caseSensitiveSearch,
                                  wholeWord: _wholeWordSearch,
                                  onCaseSensitiveToggle: () {
                                    setState(() {
                                      _caseSensitiveSearch =
                                          !_caseSensitiveSearch;
                                      _findText(_findController.text);
                                    });
                                  },
                                  onWholeWordToggle: () {
                                    setState(() {
                                      _wholeWordSearch = !_wholeWordSearch;
                                      _findText(_findController.text);
                                    });
                                  },
                                  onClose: () {
                                    setState(() {
                                      _showFindBar = false;
                                      _clearFindResults();
                                    });
                                  },
                                  findResults: _findResults,
                                  currentFindIndex: _currentFindIndex,
                                  onFindPrevious: _findPrevious,
                                  onFindNext: _findNext,
                                ),
                              // Expanded code editor
                              Expanded(
                                child: CodeEditor(
                                  // Use the standard line numbers and code folding indicators
                                  indicatorBuilder: (
                                    context,
                                    editingController,
                                    chunkController,
                                    notifier,
                                  ) {
                                    return Row(
                                      children: [
                                        DefaultCodeLineNumber(
                                          controller: editingController,
                                          notifier: notifier,
                                        ),
                                        DefaultCodeChunkIndicator(
                                          width: 20,
                                          controller: chunkController,
                                          notifier: notifier,
                                        ),
                                      ],
                                    );
                                  },
                                  controller: _textController,
                                  focusNode: _textFieldFocusNode,
                                  // Enable word wrapping to improve readability
                                  wordWrap: true,
                                  // Apply optimized styling
                                  style: CodeEditorStyle(
                                    fontSize: 12,
                                    codeTheme: CodeHighlightTheme(
                                      languages: {
                                        'latex': CodeHighlightThemeMode(
                                          mode: langLatex,
                                        ),
                                      },
                                      theme: atomOneLightTheme,
                                    ),
                                  ),
                                  // Use class scoped scroll controllers for better state management
                                  scrollController: CodeScrollController(
                                    verticalScroller: _verticalScrollController,
                                    horizontalScroller:
                                        _horizontalScrollController,
                                  ),
                                  // Use the default chunk analyzer for auto-folding of braces
                                  chunkAnalyzer: DefaultCodeChunkAnalyzer(),
                                  onChanged: (value) {
                                    // Get the app state before async operation
                                    final currentAppState = _getState(context);
                                    // Use Future.microtask to avoid updating during build phase
                                    Future.microtask(() {
                                      final currentContent =
                                          _textController.text;

                                      // Only mark as changed if the content is actually different from the last saved content
                                      final contentActuallyChanged =
                                          currentContent != _lastSavedContent;

                                      // Update the editor state when text changes
                                      final newEditorState = currentAppState
                                          .editor
                                          .copyWith(
                                            content: currentContent,
                                            timestamp:
                                                DateTime.now()
                                                    .millisecondsSinceEpoch,
                                          );
                                      currentAppState.updateEditor(
                                        newEditorState,
                                      );

                                      // Only set _contentChanged to true if the content actually differs from last saved
                                      if (contentActuallyChanged &&
                                          !_contentChanged) {
                                        setState(() {
                                          _contentChanged = true;
                                        });
                                      }
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                ),
              ),

              // Draggable divider
              GestureDetector(
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    // Update split ratio based on drag delta
                    _splitRatio += details.delta.dx / screenWidth;
                    // Constrain split ratio to sensible range (20% - 80%)
                    _splitRatio = _splitRatio.clamp(0.2, 0.8);
                  });
                },
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: Container(
                    width: 8,
                    color: Theme.of(context).dividerColor,
                    child: Center(
                      child: Container(
                        width: 2,
                        height: context.sizes.controlHeight,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurface
                              .withValues(alpha: context.alpha.a80),
                          borderRadius: BorderRadius.circular(context.radius.s),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Preview section
              Expanded(
                child: Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: _buildPreviewContent(appState),
                ),
              ),
            ],
          ),
        ),

        // Tool Console (manual JSON input to call tools)
        ValueListenableBuilder<bool>(
          valueListenable: _showAiPanel,
          builder: (context, show, _) {
            if (!show) return const SizedBox.shrink();
            return const EditorAiPanel();
          },
        ),

        // Tool Console (manual JSON input to call tools)
        ValueListenableBuilder<bool>(
          valueListenable: _showToolConsole,
          builder: (context, show, _) {
            if (!show) return const SizedBox.shrink();
            return _ToolConsole();
          },
        ),

        // Lower status bar
        Container(
          color: Theme.of(
            context,
          ).colorScheme.surface.withValues(alpha: context.alpha.a20),
          padding: EdgeInsets.symmetric(
            horizontal: context.spacing.m,
            vertical: context.spacing.xxs,
          ),
          child: Row(
            children: [
              Text(
                appState.currentTexFile == null
                    ? 'No file selected'
                    : 'File: ${appState.currentTexFile}',
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              // Add an indicator to show if file has unsaved changes
              if (_contentChanged)
                Row(
                  children: [
                    Icon(
                      Icons.data_saver_off,
                      size: context.sizes.iconM,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    Text(
                      ' Modified',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              if (!_contentChanged)
                Row(
                  children: [
                    Icon(
                      Icons.data_saver_off,
                      size: context.sizes.iconM,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    Text(
                      ' Saved',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              SizedBox(width: context.spacing.s),
              OutlinedButton.icon(
                onPressed: () => _showAiPanel.value = !_showAiPanel.value,
                icon: const Icon(Icons.smart_toy),
                label: const Text('AI Assistant'),
              ),
              SizedBox(width: context.spacing.xs),
              OutlinedButton.icon(
                onPressed:
                    () => _showToolConsole.value = !_showToolConsole.value,
                icon: const Icon(Icons.extension),
                label: const Text('Tool Console'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ToolConsole extends StatefulWidget {
  @override
  State<_ToolConsole> createState() => _ToolConsoleState();
}

class _ToolConsoleState extends State<_ToolConsole> {
  final TextEditingController _input = TextEditingController(
    text: '{"tool":"get_selection","args":{}}',
  );
  String _output = '';

  Future<void> _run() async {
    try {
      final actions = Provider.of<EditorActions?>(context, listen: false);
      if (actions == null) {
        setState(() => _output = 'EditorActions not found');
        return;
      }
      final registry =
          ToolRegistry()
            ..register(ReplaceSelectionTool(actions))
            ..register(ReplaceRangeTool(actions))
            ..register(InsertAtCursorTool(actions))
            ..register(ApplyEditsTool(actions))
            ..register(GetDocumentTool(actions))
            ..register(GetRangeTool(actions))
            ..register(GetLinesTool(actions))
            ..register(GetSelectionTool(actions))
            ..register(GetCursorTool(actions))
            ..register(GetContextTool(actions))
            ..register(FindTool(actions));

      final res = await ToolCallParser.run(_input.text, registry);
      setState(() {
        _output = 'calls=${res.calls.length}\nresults=${res.results}';
      });
    } catch (e) {
      setState(() => _output = 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: context.spacing.xs),
      padding: EdgeInsets.all(context.spacing.s),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
          alpha: context.alpha.a30,
        ),
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(context.radius.m),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tool Console (JSON)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          SizedBox(height: context.spacing.xs),
          TextField(
            controller: _input,
            maxLines: 6,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          SizedBox(height: context.spacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _run,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run'),
            ),
          ),
          SizedBox(height: context.spacing.xs),
          Container(
            padding: EdgeInsets.all(context.spacing.xs),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(context.radius.s),
            ),
            child: Text(
              _output,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class FindBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool caseSensitive;
  final bool wholeWord;
  final VoidCallback onCaseSensitiveToggle;
  final VoidCallback onWholeWordToggle;
  final VoidCallback onClose;
  final List findResults;
  final int currentFindIndex;
  final VoidCallback onFindPrevious;
  final VoidCallback onFindNext;

  const FindBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.caseSensitive,
    required this.wholeWord,
    required this.onCaseSensitiveToggle,
    required this.onWholeWordToggle,
    required this.onClose,
    required this.findResults,
    required this.currentFindIndex,
    required this.onFindPrevious,
    required this.onFindNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.spacing.m,
        vertical: context.spacing.xs,
      ),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          // Find input field
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: context.spacing.s,
                  vertical: context.spacing.xs,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(context.radius.s),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                hintText: 'Find in file...',
                hintStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                ),
                prefixIcon: Icon(
                  Icons.search,
                  size: context.sizes.iconM,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: context.alpha.a70),
                ),
              ),
              onChanged: (value) {
                // Search is handled by the listener in initState
              },
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
              ),
            ),
          ),
          SizedBox(width: context.spacing.xs),
          // Result counter
          if (findResults.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(context.radius.s),
              ),
              child: Text(
                '${currentFindIndex + 1} of ${findResults.length}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 12,
                ),
              ),
            ),
          SizedBox(width: context.spacing.xs),
          // Previous/Next buttons
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_up),
            onPressed: findResults.isNotEmpty ? onFindPrevious : null,
            tooltip: 'Previous match (Shift+F3)',
            iconSize: context.sizes.iconL,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down),
            onPressed: findResults.isNotEmpty ? onFindNext : null,
            tooltip: 'Next match (F3)',
            iconSize: context.sizes.iconL,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          SizedBox(width: context.spacing.xs),
          // Case sensitive toggle
          Tooltip(
            message: 'Match case',
            child: InkWell(
              onTap: onCaseSensitiveToggle,
              child: Container(
                padding: EdgeInsets.all(context.spacing.xs - 2),
                decoration: BoxDecoration(
                  color:
                      caseSensitive
                          ? Theme.of(context).colorScheme.primary.withValues(
                            alpha: context.alpha.a30,
                          )
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(context.radius.s),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Text(
                  'Aa',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: context.spacing.xs),
          // Whole word toggle
          Tooltip(
            message: 'Match whole word',
            child: InkWell(
              onTap: onWholeWordToggle,
              child: Container(
                padding: EdgeInsets.all(context.spacing.xs - 2),
                decoration: BoxDecoration(
                  color:
                      wholeWord
                          ? Theme.of(context).colorScheme.primary.withValues(
                            alpha: context.alpha.a30,
                          )
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(context.radius.s),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Text(
                  'W',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: context.spacing.xs),
          // Close button
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: onClose,
            tooltip: 'Close (Escape)',
            iconSize: context.sizes.iconL,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ],
      ),
    );
  }
}
