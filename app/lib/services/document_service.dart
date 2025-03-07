import 'package:flutter/material.dart';
import '../models/document.dart';

class DocumentService {
  // Singleton pattern
  static final DocumentService _instance = DocumentService._internal();
  factory DocumentService() => _instance;
  DocumentService._internal() {
    // Initialize with some sample documents
    _initializeSampleDocuments();
  }

  // List to store documents (in-memory only)
  final List<Document> _documents = [];
  
  // Initialize with some sample documents for testing
  void _initializeSampleDocuments() {
    _documents.add(
      Document(
        id: '1',
        title: 'Sample LaTeX Document',
        description: 'A sample document for testing',
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        lastModified: DateTime.now().subtract(const Duration(days: 2)),
        author: 'User',
        color: Colors.blue,
        category: 'Sample',
        mainFile: 'main.tex',
        files: [
          TexFile(
            name: 'main.tex',
            content: '\\documentclass{article}\n\\title{Sample Document}\n\\begin{document}\n\\maketitle\nHello LaTeX World!\n\\end{document}',
            lastModified: DateTime.now().subtract(const Duration(days: 2)),
          ),
        ],
      ),
    );
    
    _documents.add(
      Document(
        id: '2',
        title: 'Another Sample Document',
        description: 'A second sample for testing',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
        lastModified: DateTime.now().subtract(const Duration(days: 15)),
        author: 'User',
        color: Colors.green,
        category: 'Template',
        mainFile: 'main.tex',
        files: [
          TexFile(
            name: 'main.tex',
            content: '\\documentclass{article}\n\\title{Another Sample}\n\\begin{document}\n\\maketitle\nThis is the second document\n\\end{document}',
            lastModified: DateTime.now().subtract(const Duration(days: 15)),
          ),
        ],
      ),
    );
  }

  // Method to get documents (returns the in-memory list)
  Future<List<Document>> getDocuments() async {
    // In a real implementation, this would fetch from storage or network
    return Future.value(_documents);
  }

  // Method to get a document by ID
  Future<Document?> getDocumentById(String id) async {
    final doc = _documents.firstWhere(
      (doc) => doc.id == id,
      orElse: () => throw Exception('Document not found'),
    );
    return Future.value(doc);
  }

  // Method to update a document
  Future<void> updateDocument(Document document) async {
    for (int i = 0; i < _documents.length; i++) {
      if (_documents[i].id == document.id) {
        _documents[i] = document;
        break;
      }
    }
  }

  // Method to update a file in a document
  Future<void> updateFile(String documentId, String fileName, String newContent) async {
    for (int i = 0; i < _documents.length; i++) {
      if (_documents[i].id == documentId) {
        final doc = _documents[i];
        final updatedFiles = List<TexFile>.from(doc.files);
        
        for (int j = 0; j < updatedFiles.length; j++) {
          if (updatedFiles[j].name == fileName) {
            updatedFiles[j] = TexFile(
              name: fileName,
              content: newContent,
              lastModified: DateTime.now(),
            );
            break;
          }
        }
        
        // Create a new Document with updated files and lastModified
        _documents[i] = Document(
          id: doc.id,
          title: doc.title,
          description: doc.description,
          createdAt: doc.createdAt,
          lastModified: DateTime.now(),
          author: doc.author,
          color: doc.color,
          category: doc.category,
          mainFile: doc.mainFile,
          files: updatedFiles,
        );
        break;
      }
    }
  }

  // Method to add a new document
  Future<Document> createDocument(String title, String initialContent) async {
    final newId = (_documents.length + 1).toString();
    
    final document = Document(
      id: newId,
      title: title,
      description: 'Created document',
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      author: 'User',
      color: Colors.blue,
      category: 'Document',
      mainFile: 'main.tex',
      files: [
        TexFile(
          name: 'main.tex',
          content: initialContent,
          lastModified: DateTime.now(),
        ),
      ],
    );
    
    _documents.add(document);
    return document;
  }

  // Method to delete a document
  Future<void> deleteDocument(String id) async {
    _documents.removeWhere((doc) => doc.id == id);
  }

  // Get recent documents (sorted by last modified date)
  Future<List<Document>> getRecentDocuments({int limit = 3}) async {
    final sortedDocs = List<Document>.from(_documents)
      ..sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return sortedDocs.take(limit).toList();
  }

  // Get document statistics
  Future<Map<String, int>> getDocumentStats() async {
    return {
      'total': _documents.length,
      'recent': (await getRecentDocuments(limit: 5)).length,
      'shared': 0,
    };
  }

  // Get all categories
  Future<List<String>> getAllCategories() async {
    final categories = _documents.map((doc) => doc.category).toSet().toList();
    categories.sort();
    return ['All', ...categories];
  }

  // Get documents by category
  Future<List<Document>> getDocumentsByCategory(String category) async {
    if (category.toLowerCase() == 'all') {
      return _documents;
    }
    return _documents.where((doc) => doc.category == category).toList();
  }
} 