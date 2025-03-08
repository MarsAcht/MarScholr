import 'package:flutter/material.dart';

/// Global color palette for the application
/// All colors in the app should reference these values
class AppColors {
  // Primary colors
  static const Color primary = Color(0xFF4CAF50);
  static const Color primaryLight = Color(0xFF80E27E);
  static const Color primaryDark = Color(0xFF087F23);

  // Surface colors
  static const Color surface = Color(0xFF2A2E34);
  static const Color surfaceLight = Color(0xFF3C4043);
  static const Color surfaceDark = Color(0xFF1E1E1E);

  // Background colors
  static const Color background = Color(0xFF121212);
  static const Color editorBackground = Color(0xFF1E1E1E);
  static const Color lineNumbersBackground = Color(0xFF2D2D2D);

  // Text colors
  static const Color onPrimary = Colors.white;
  static const Color onSurface = Colors.white;
  static const Color onBackground = Colors.white;
  static const Color textSecondary = Color(0xFF808080);
  static const Color lineNumber = Color(0xFFAAAAAA);

  // Status colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Colors.red;
  static const Color warning = Colors.orange;
  static const Color info = Colors.blue;

  // Divider and border colors
  static const Color divider = Color(0xFF1E1E1E);
  static const Color border = Color(0xFF3C4043);

  // Overlay colors
  static const Color overlay = Color(0x80000000);
  
  // Utility method to create a color with custom alpha
  static Color withAlpha(Color color, int alpha) {
    return color.withAlpha(alpha);
  }
} 