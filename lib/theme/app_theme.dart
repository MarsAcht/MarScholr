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
/// Provides macOS-inspired dark theme colors
class AppTheme {
  // Base colors
  static const Color accent = Color(0xFF0A84FF);       // macOS blue accent (dark mode)
  static const Color success = Color(0xFF30D158);      // macOS green (dark mode)
  static const Color warning = Color(0xFFFF9F0A);      // macOS orange (dark mode)
  static const Color error = Color(0xFFFF453A);        // macOS red (dark mode)
  static const Color info = Color(0xFF64D2FF);         // macOS light blue (dark mode)
  
  // Theme colors
  static const Color background = Color(0xFF1E1E1E);   // Background (macOS dark gray)
  static const Color surface = Color(0xFF2D2D2D);      // Surface
  static const Color surfaceVariant = Color(0xFF3D3D3D); // Surface variant
  static const Color highlight = Color(0xFF3A3E42);    // Subtle highlight color
  static const Color border = Color(0xFF494949);       // Border
  static const Color divider = Color(0xFF494949);      // Divider
  
  // Text colors
  static const Color text = Color(0xFFFFFFFF);         // Primary text
  static const Color textSecondary = Color(0xFFAAAAAA); // Secondary text
  static const Color textDisabled = Color(0xFF666666); // Disabled text
  
  // Editor specific colors (keeping these for compatibility)
  static const Color editorBackground = Color(0xFF2D2D2D); // Editor background
  static const Color lineNumbersBackground = Color(0xFF1E1E1E); // Line numbers background
  static const Color lineNumber = Color(0xFF888888);   // Line number text
  static Color editorDivider = Colors.white.withValues(alpha: 0.2);
  static Color appBarBackground = Color(0xFF2D2D2D);
  // static const Color appBarLine = Colors.white70;
  static const Color appBarLine = Colors.black;

  // background gradient
  static List<Color> backgroundGradient = [
    Colors.grey.shade900,
    Colors.grey.shade800,
  ];
  
  // Utility method to create a color with custom alpha
  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }

  /// Get the theme
  static ThemeData getTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        primaryContainer: accent,
        secondary: text,
        surface: surface,
        background: background,
        error: error,
        onPrimary: Colors.black,
        onSecondary: Colors.black,
        onSurface: text,
        onBackground: text,
        onError: Colors.black,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        foregroundColor: text,
        backgroundColor: appBarBackground.withValues(alpha: 0.8),
        shape: Border(
          bottom: BorderSide(
            color: appBarLine,
            width: 0.5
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
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textDisabled),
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