# LaTeX Editor Flutter App

A cross-platform Flutter application for editing and previewing LaTeX documents.

## Features

- Split-pane layout with code editor and PDF preview
- File tree navigation for document structure
- Real-time LaTeX compilation and preview
- Toggle between code and visual editor modes
- Syntax highlighting for LaTeX
- Responsive design for various screen sizes

## Project Structure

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

## Getting Started

1. Ensure you have Flutter installed on your machine
2. Clone this repository
3. Run `flutter pub get` to install dependencies
4. Run `flutter run` to start the application

## Dependencies

- provider: State management
- flutter_code_editor: Code editing with syntax highlighting
- flutter_pdfview: PDF rendering
- flutter_split_view: Split-pane layout
- lucide_icons: Icon pack
- flutter_tex: LaTeX rendering

## Design

The application follows a dark theme with the following color scheme:
- Background: `Color(0xFF2A2E34)`
- Accent color: `Color(0xFF4CAF50)`
- Editor Background: `Color(0xFF1E1E1E)`
- Text: `Colors.white`

## Responsive Layout

The application is designed to be responsive with the following breakpoints:
- Tablet: 768px
- Desktop: 1024px
- Large: 1440px
- XLarge: 1920px

## License

This project is licensed under the MIT License - see the LICENSE file for details.
