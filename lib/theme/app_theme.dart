import 'package:flutter/material.dart';

/// Extension on Color to provide withValues method
extension ColorExtension on Color {
  Color withValues({int? red, int? green, int? blue, double? alpha}) {
    return Color.fromARGB(
      alpha != null ? (alpha * 255).round() : this.alpha,
      red ?? this.red,
      green ?? this.green,
      blue ?? this.blue,
    );
  }
}

/// App theme configuration
/// Provides macOS-inspired theme colors
class AppTheme {
  // Base colors
  static const Color accent = Color(0xFF007AFF);       // macOS blue accent
  static const Color success = Color(0xFF34C759);      // macOS green
  static const Color warning = Color.fromRGBO(255, 149, 0, 1);      // macOS orange
  static const Color error = Color(0xFFFF3B30);        // macOS red
  static const Color info = Color(0xFF5AC8FA);         // macOS light blue
  
  // Theme colors
  static const Color background = Color(0xFFF5F5F7);     // Background (macOS light gray)
  static const Color surface = Colors.white;             // Surface
  static const Color surfaceVariant = Color(0xFFEFEFEF); // Surface variant
  static const Color border = Color(0xFFD1D1D6);         // Border
  static const Color divider = Color(0xFFD1D1D6);        // Divider
  
  // Text colors
  static const Color text = Color(0xFF000000);           // Primary text
  static const Color textSecondary = Color(0xFF666666);  // Secondary text
  static const Color textDisabled = Color(0xFFAAAAAA);   // Disabled text
  
  // Editor specific colors (keeping these for compatibility)
  static const Color editorBackground = Colors.grey;    // Editor background
  static const Color lineNumbersBackground = Color(0xFF2D2D2D); // Line numbers background
  static const Color lineNumber = Color(0xFFAAAAAA);          // Line number text
  static Color editorDivider = Colors.black.withValues(alpha: 0.5);
  static Color appBarBackground = Colors.grey;
  static Color appBarLine = Colors.grey;

  // side bar colors
  static Color sideBarBackground = Colors.grey;
  
  // Utility method to create a color with custom alpha
  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }

  /// Get the theme
  static ThemeData getTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: accent,
        primaryContainer: accent,
        secondary: text,
        surface: surface,
        background: background,
        error: error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: text,
        onBackground: text,
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        foregroundColor: text,
        backgroundColor: appBarBackground,
        shape: Border(
          bottom: BorderSide(
            color: appBarLine.withValues(alpha: 0.3),
            width: 1
          )
        ),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: surface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dialogTheme: const DialogTheme(
        backgroundColor: surface,
      ),
      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(
        color: text,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: text),
        bodyMedium: TextStyle(color: text),
        bodySmall: TextStyle(color: textSecondary),
        titleLarge: TextStyle(color: text),
        titleMedium: TextStyle(color: text),
        titleSmall: TextStyle(color: text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: accent),
          borderRadius: BorderRadius.circular(8),
        ),
        fillColor: surfaceVariant,
        filled: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: const BorderSide(color: accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      toggleButtonsTheme: const ToggleButtonsThemeData(
        selectedColor: Colors.white,
        fillColor: accent,
        color: textSecondary,
        borderColor: border,
        selectedBorderColor: accent,
      ),
    );
  }
} 