import 'package:flutter/material.dart';
import 'app_colors.dart';

/// App theme configuration
/// Provides light and dark themes using our color palette
class AppTheme {
  /// Get the dark theme
  static ThemeData getDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        primaryContainer: AppColors.primaryDark,
        secondary: AppColors.onSurface,
        surface: AppColors.surface,
        // background: AppColors.background,
        error: AppColors.error,
        onPrimary: AppColors.onPrimary,
        onSecondary: AppColors.onSurface,
        onSurface: AppColors.onSurface,
        // onBackground: AppColors.onBackground,
        onError: AppColors.onPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        centerTitle: true,
      ),
      cardTheme: const CardTheme(
        color: AppColors.surface,
      ),
      dialogTheme: const DialogTheme(
        backgroundColor: AppColors.surface,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.onSurface,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: AppColors.onSurface),
        bodyMedium: TextStyle(color: AppColors.onSurface),
        bodySmall: TextStyle(color: AppColors.textSecondary),
        titleLarge: TextStyle(color: AppColors.onSurface),
        titleMedium: TextStyle(color: AppColors.onSurface),
        titleSmall: TextStyle(color: AppColors.onSurface),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.primary),
          borderRadius: BorderRadius.circular(8),
        ),
        fillColor: AppColors.surfaceLight,
        filled: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
        ),
      ),
      toggleButtonsTheme: const ToggleButtonsThemeData(
        selectedColor: AppColors.onPrimary,
        fillColor: AppColors.primary,
        color: AppColors.textSecondary,
        borderColor: AppColors.border,
        selectedBorderColor: AppColors.primary,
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