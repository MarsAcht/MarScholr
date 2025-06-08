import 'package:flutter/material.dart';
import '../errors/file_system_exceptions.dart';

class ErrorHandler {
  static void showError(
    BuildContext context,
    String error, [
    Exception? exception,
  ]) {
    if (!context.mounted) return;

    String message = error;
    Color backgroundColor = Theme.of(context).colorScheme.error;

    // Customize message based on exception type
    if (exception is FileSystemException) {
      switch (exception.runtimeType) {
        case PathNotFoundException _:
          message = 'File or folder not found';
          break;
        case AccessDeniedException _:
          message = 'Access denied';
          break;
        case FileAlreadyExistsException _:
          message = 'File already exists';
          break;
        case InvalidFileTypeException _:
          message = 'Unsupported file type';
          break;
        default:
          message = exception.message;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static void showSuccess(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static void showWarning(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.errorContainer,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
