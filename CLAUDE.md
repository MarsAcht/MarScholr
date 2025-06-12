# LaTeX Editor Flutter App

This is a comprehensive cross-platform LaTeX editor built with Flutter that provides real-time editing, PDF compilation, and AI-powered assistance.

## Quick Commands

```bash
# Development
flutter run -d macos          # Run on macOS
flutter run -d windows        # Run on Windows  
flutter run -d linux          # Run on Linux
flutter run -d android        # Run on Android
flutter run -d ios           # Run on iOS
flutter run -d chrome         # Run in browser

# Production builds
flutter build macos          # Build macOS app
flutter build windows        # Build Windows app
flutter build linux          # Build Linux app
flutter build apk           # Build Android APK
flutter build ios           # Build iOS app
flutter build web           # Build web app

# Development tools
flutter pub get             # Install dependencies
flutter analyze            # Run static analysis
flutter test               # Run tests
flutter clean              # Clean build artifacts
```

## Project Architecture

### Core Technologies
- **Flutter SDK**: ^3.7.0 - Cross-platform UI framework
- **Provider**: State management pattern
- **WebAssembly PDFTeX**: Client-side LaTeX compilation
- **TeX Live**: Complete LaTeX distribution (~200MB embedded)

### Key Dependencies
- `flutter_js`: JavaScript engine for WebAssembly PDFTeX
- `pdfrx`: PDF viewing and rendering
- `re_editor`: Advanced code editor with syntax highlighting
- `flutter_markdown`: Markdown rendering
- `path_provider`: File system access
- `file_picker`: File selection dialogs
- `flutter_fancy_tree_view`: File tree navigation
- `http`: API communication for AI chat

### Application Structure
```
lib/
├── main.dart                    # App entry point
├── app_state.dart              # Global state management
├── shared/                     # Shared components and services
│   ├── pages/tab_container.dart # VS Code-like tab system
│   ├── services/               # Cross-app services
│   ├── models/user_settings.dart # User settings model and service
│   └── widgets/                # Reusable UI components
├── setting_page/              # Settings functionality
│   └── setting_page.dart      # Settings dialog (floating popup)
├── editor_page/               # LaTeX editor functionality
│   ├── services/pdf_compilation_service.dart # PDF compilation engine
│   ├── widgets/editor.dart    # Code editor component
│   └── pages/editor_page.dart # Main editor interface
├── project_page/              # Project management
│   ├── services/file_system_service.dart # File operations
│   └── models/project.dart    # Project data model
├── chat_page/                 # AI chat integration
│   ├── services/chat_service.dart # AI API integration
│   └── widgets/chat_widget.dart # Chat interface
└── core/                      # Core utilities and services
    ├── overlay/               # Overlay management system
    ├── result/                # Result type for error handling
    └── services/              # Core services
```

## Key Features

### LaTeX Editor
- Real-time syntax highlighting with `re_editor`
- Split-pane layout: file tree + editor + PDF preview
- WebAssembly PDFTeX compilation (no server required)
- Complete TeX Live distribution embedded
- Project-based file management

### AI Chat Integration
- Siliconflow API integration for LaTeX assistance
- Streaming and non-streaming responses
- Chat history management
- Configurable AI models

### Project Management
- Cross-platform file system integration
- User-selectable project directories
- File validation and security checks
- Support for nested project structures

### Multi-Tab Interface
- VS Code-like tab management
- Dynamic tab creation/closure
- State preservation across tabs
- Event-driven updates

### Settings Management
- Floating popup dialog interface (not a tab)
- AI Chat settings (API key, model configuration, advanced parameters)
- UI settings (dark mode, editor theme)
- Real-time validation and user feedback
- Secure local storage of API keys

## Development Guidelines

### State Management
- Use **Provider** pattern for reactive state updates
- Global state in `app_state.dart`
- Project-specific states isolated per editor instance
- Event bus (`shared/services/event_bus.dart`) for loose coupling

### File Operations
- All file operations go through `FileSystemService`
- Cross-platform path handling with `path` package
- File validation and security checks mandatory
- Use `AppDirectoriesService` for app-specific directories

### Error Handling
- Use `Result<T>` type from `core/result/result.dart`
- Centralized error handling via `ErrorHandler`
- User-friendly error messages via `SnackbarUtils`
- File system exceptions in `core/errors/file_system_exceptions.dart`

### Code Style
- Follow Flutter/Dart conventions
- Use Provider pattern for state management
- Prefer composition over inheritance
- Keep widgets small and focused
- Extract reusable logic into services

### Settings Architecture
- Use `SettingsDialog.show(context)` to open settings popup
- Settings tab in tab bar opens dialog instead of switching content
- All settings managed through `UserSettingsService` in `shared/models/user_settings.dart`
- Settings persist locally using `shared_preferences`
- Validation includes range checks for AI model parameters

## Special Considerations

### LaTeX Compilation
- WebAssembly PDFTeX runs in JavaScript context via `flutter_js`
- TeX Live distribution in `assets/texlive/` (~200MB)
- JavaScript bridge files in `assets/js/`
- Isolated compilation environments per project
- Base64 encoding for file transfer between Dart and JS

### File System Security
- All file operations validated
- User cannot access files outside selected directories
- Cross-platform path resolution
- Proper error handling for file system operations

### AI Chat
- API key stored securely in shared preferences
- Streaming responses for real-time chat experience
- Error handling for network failures
- Rate limiting and retry logic
- Configurable models via settings dialog
- Advanced parameters: temperature, top P/K, frequency penalty

### Settings Dialog
- Floating popup design with responsive sizing (max 800x700)
- Material 3 design with proper theming
- Form validation with immediate feedback
- Organized into logical sections (AI Chat, Interface)
- Cancel/Save button layout with confirmation

### Performance
- Lazy loading of editor components
- Efficient PDF rendering with `pdfrx`
- State management optimized for large projects
- Asset bundling optimized for web deployment

## Common Issues

### WebAssembly/JavaScript Issues
- Ensure `flutter_js` is properly initialized before PDF compilation
- JavaScript errors are logged to console and handled gracefully
- TeX Live assets must be accessible in web deployment

### File System Permissions
- macOS: May require additional entitlements for file access
- Windows: Path length limitations may apply
- Web: Limited to browser file system APIs

### Cross-Platform Considerations
- Different platform folders handle platform-specific configurations
- Asset paths may differ between platforms
- Native features require platform channels where applicable

## Known Bugs and Fixes

### PDF Viewer Caching Issue (FIXED)
**Problem**: PDF viewer not showing newly compiled files, displaying cached old versions instead.

**Root Cause**: 
- `PdfViewer.file()` widget caches PDFs based on file path
- When same file path is reused after recompilation, viewer doesn't reload
- PDF path processing in `pdf_viewer.dart:300` removes query parameters, preventing cache busting

**Fix Applied** (`editor.dart:260`):
```dart
// Add cache-busting timestamp to PDF path
_currentPdfPath = '${result.pdfPath!}?t=${DateTime.now().millisecondsSinceEpoch}';
```

**Prevention**: Always append timestamp or unique identifier to PDF paths when content changes.

### File Saving Not Working (FIXED)
**Problem**: Files appear to save (no errors shown) but content is not actually written to disk.

**Root Cause**: 
- `ProjectEditorState.updateFileContent()` only updated in-memory state
- No actual file system write operation was performed
- `EditorStateAdapter.updateCurrentFileContent()` always returned `true` regardless of actual save status

**Fix Applied**:
1. **Updated `ProjectEditorState.updateFileContent()`** (`project_editor_state.dart:105-135`):
   - Made method `async` and return `Future<bool>`
   - Added actual file writing via `_fileSystemService.writeFile()`
   - Proper file path resolution for both direct paths and directory+filename
   - Only update in-memory state if file write succeeds
   - Added error handling with try-catch

2. **Updated `EditorStateAdapter.updateCurrentFileContent()`** (`editor_state_adapter.dart:61-63`):
   - Now properly awaits async file operation
   - Returns actual success result from file writing

**Prevention**: 
- Always ensure state update methods that claim to save data actually perform I/O operations
- Use proper async/await patterns for file operations
- Return meaningful success/failure indicators
- Test file operations by checking actual file content on disk

### State Management Isolation
**Important**: The editor uses isolated `ProjectEditorState` instances per tab to prevent cross-tab interference. Always ensure:
- File operations go through the correct state instance
- Async operations properly await completion before updating UI
- Error states are properly propagated to prevent silent failures

## Testing

### Running Tests
```bash
flutter test                  # Run all tests
flutter test test/widget_test.dart  # Run specific test file
```

### Test Structure
- Widget tests in `test/` directory
- Mock services for testing file operations
- Provider testing utilities for state management tests

## Deployment

### Platform-Specific Notes
- **macOS**: Configured in `macos/` with proper entitlements
- **Windows**: CMake configuration in `windows/`
- **Linux**: CMake configuration in `linux/`
- **Web**: Assets must be properly served for WebAssembly
- **Mobile**: Standard Flutter mobile deployment

### Asset Management
- Large TeX Live assets (~200MB) impact app size
- Consider asset optimization for mobile deployments
- Web deployment requires proper asset serving configuration