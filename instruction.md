Create detailed components for a cross-platform Flutter application with these requirements:

1. **Project Structure:**
```
lib/
├── components/
│   ├── layout/
│   │   ├── sidebar.dart
│   │   ├── editor.dart
│   │   ├── preview.dart
│   │   └── toolbar.dart
│   ├── features/
│   │   ├── file_tree.dart
│   │   ├── code_editor.dart
│   │   └── pdf_viewer.dart
│   └── shared/
│       └── widgets/
├── assets/
│   └── images/
├── utils/
├── models/
└── main.dart
```

2. **Navigation Elements:**
- Top AppBar with actions: Menu, Home, Review, Share, Submit, History, Layout, Chat.
- Left Drawer or fixed sidebar (250px width) containing:
  - File tree showing `.tex` files.
  - File outline panel below file tree.

3. **Layout Components:**
- Split-pane layout:
  - Left: Code editor.
  - Right: Real-time PDF preview pane.
- Top toolbar: fixed height (40px), spans full width.
- Main content area with responsive width.
- Bottom status bar showing compilation status, page counter "1/26", and zoom level "92%".

4. **Content Sections:**
- Code editor with line numbers, LaTeX syntax highlighting.
- PDF preview panel displaying the compiled document.
- Interactive file tree for document structure navigation.

5. **Interactive Controls:**
- Toggle between "Code Editor" and "Visual Editor" views.
- Recompile button (dropdown).
- Zoom controls (+/- buttons).
- Text formatting toolbar (Bold, Italic).
- Search functionality within document and file tree.

6. **State Management (using Provider or Bloc):**
```dart
class AppState {
  EditorState editor;
  PreviewState preview;
  CompilationState compilation;
}

class EditorState {
  String currentFile;
  String content;
  CursorPosition cursor;
  TextSelection selection;
}

class PreviewState {
  double zoom;
  int page;
  bool loading;
}

class CompilationState {
  String status; // 'idle', 'compiling', 'error'
  List<String> errors;
}
```

7. **Routing:**
```dart
routes: {
  '/documents/:id': (context) => DocumentPage(),
  '/settings': (context) => SettingsPage(),
  '/history': (context) => HistoryPage(),
  '/share': (context) => SharePage(),
}
```

8. **Colors and Styles:**
- Background: `Color(0xFF2A2E34)`
- Accent color for buttons: `Color(0xFF4CAF50)`
- Text: `Colors.white`
- Editor Background: `Color(0xFF1E1E1E)`
- Secondary text: `Color(0xFF808080)`

9. **Responsive Layout:**
- Sidebar width fixed at 250px.
- Split view responsive (40%-60% flexible for editor and preview).
- Vertical spacing: 8px between components.
- Horizontal padding: 16px in content areas.
- Use MediaQuery for responsive breakpoints:
  - Tablet: 768px
  - Desktop: 1024px
  - Large: 1440px
  - XLarge: 1920px

10. **Assets:**
- Use placeholder images from picsum.photos when images are necessary.
- Ensure assets are correctly declared in `pubspec.yaml`.

11. **Icons:**
- Utilize icons from `lucide_icons` Flutter package, keeping consistency with original design specifications.

