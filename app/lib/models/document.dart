import 'package:flutter/material.dart';

class TexFile {
  final String name;
  final String content;
  final DateTime lastModified;

  TexFile({
    required this.name,
    required this.content,
    required this.lastModified,
  });
}

class Document {
  final String id;
  final String title;
  final String description;
  final DateTime createdAt;
  final DateTime lastModified;
  final String author;
  final Color color;
  final List<TexFile> files;
  final String? mainFile;
  final String category;

  Document({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
    required this.lastModified,
    required this.author,
    required this.color,
    required this.files,
    this.mainFile,
    required this.category,
  });

  String get lastEditedString {
    final now = DateTime.now();
    final difference = now.difference(lastModified);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays < 2) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else {
      return '${lastModified.day}/${lastModified.month}/${lastModified.year}';
    }
  }
} 