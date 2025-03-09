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
  static const Color warning = Color(0xFFFF9500);      // macOS orange
  static const Color error = Color(0xFFFF3B30);        // macOS red
  static const Color info = Color(0xFF5AC8FA);         // macOS light blue
  
  // Dark theme colors
  static const Color darkBackground = Color(0xFF1E1E1E);      // Dark background
  static const Color darkSurface = Color(0xFF2A2A2A);         // Dark surface
  static const Color darkSurfaceVariant = Color(0xFF3A3A3A);  // Dark surface variant
  static const Color darkBorder = Color(0xFF494949);          // Dark border
  static const Color darkDivider = Color(0xFF494949);         // Dark divider
  
  // Text colors
  static const Color darkText = Colors.white;                 // Primary text on dark
  static const Color darkTextSecondary = Color(0xFFAAAAAA);   // Secondary text on dark
  static const Color darkTextDisabled = Color(0xFF666666);    // Disabled text on dark
  
  // Editor specific colors
  static const Color editorBackground = Color(0xFF1E1E1E);    // Editor background
  static const Color lineNumbersBackground = Color(0xFF2D2D2D); // Line numbers background
  static const Color lineNumber = Color(0xFFAAAAAA);          // Line number text
  
  // Utility method to create a color with custom alpha
  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }

  /// Get the dark theme
  static ThemeData getDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        primaryContainer: accent,
        secondary: darkText,
        surface: darkSurface,
        background: darkBackground,
        error: error,
        onPrimary: darkText,
        onSecondary: darkText,
        onSurface: darkText,
        onBackground: darkText,
        onError: darkText,
      ),
      scaffoldBackgroundColor: darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkText,
        centerTitle: true,
      ),
      cardTheme: const CardTheme(
        color: darkSurface,
      ),
      dialogTheme: const DialogTheme(
        backgroundColor: darkSurface,
      ),
      dividerTheme: const DividerThemeData(
        color: darkDivider,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(
        color: darkText,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: darkText),
        bodyMedium: TextStyle(color: darkText),
        bodySmall: TextStyle(color: darkTextSecondary),
        titleLarge: TextStyle(color: darkText),
        titleMedium: TextStyle(color: darkText),
        titleSmall: TextStyle(color: darkText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: darkBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: darkBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: accent),
          borderRadius: BorderRadius.circular(8),
        ),
        fillColor: darkSurfaceVariant,
        filled: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: darkText,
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
        ),
      ),
      toggleButtonsTheme: const ToggleButtonsThemeData(
        selectedColor: darkText,
        fillColor: accent,
        color: darkTextSecondary,
        borderColor: darkBorder,
        selectedBorderColor: accent,
      ),
    );
  }

  /// Get the light theme (for future use)
  static ThemeData getLightTheme() {
    // For now, we'll just return the dark theme
    // This can be expanded later to create a proper light theme
    return getDarkTheme();
  }
} 