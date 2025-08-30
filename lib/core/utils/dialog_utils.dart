import 'package:flutter/material.dart';

class DialogUtils {
  /// Shows an input dialog with a text field
  static Future<String?> showInputDialog({
    required BuildContext context,
    required String title,
    required String labelText,
    String? hintText,
    String? initialValue,
    String actionButtonText = 'OK',
    String cancelButtonText = 'Cancel',
  }) async {
    final TextEditingController controller = TextEditingController(text: initialValue ?? '');
    
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
            border: const OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(cancelButtonText),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                Navigator.pop(context, controller.text);
              }
            },
            child: Text(actionButtonText),
          ),
        ],
      ),
    );
  }

  /// Shows a confirmation dialog
  static Future<bool?> showConfirmationDialog({
    required BuildContext context,
    required String title,
    required String content,
    String confirmButtonText = 'Confirm',
    String cancelButtonText = 'Cancel',
    bool isDangerous = false,
  }) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelButtonText),
          ),
          TextButton(
            style: isDangerous ? TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ) : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmButtonText),
          ),
        ],
      ),
    );
  }

  /// Shows a file creation dialog with name and extension fields
  static Future<Map<String, String>?> showCreateFileDialog({
    required BuildContext context,
    String title = 'Create New File',
    String defaultExtension = 'tex',
  }) async {
    final nameController = TextEditingController();
    final typeController = TextEditingController(text: defaultExtension);

    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'File Name',
                hintText: 'Enter file name (without extension)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: typeController,
              decoration: const InputDecoration(
                labelText: 'File Type',
                hintText: 'tex, md, txt, etc.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && typeController.text.isNotEmpty) {
                Navigator.of(context).pop({
                  'name': nameController.text,
                  'type': typeController.text,
                });
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

