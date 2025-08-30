import 'package:app/features/editor/domain/models/document.dart';

class Project {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime lastModified;
  final List<Document> documents;
  final String? mainDocument; // ID of the main/default document

  Project({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.lastModified,
    required this.documents,
    this.mainDocument,
  });
} 
