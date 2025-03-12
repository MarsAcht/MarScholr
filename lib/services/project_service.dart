import 'package:flutter/material.dart';
import '../models/project.dart';
import '../models/document.dart';
import '../theme/app_theme.dart';

class ProjectService {
  // Get all projects - returns an empty list
  Future<List<Project>> getProjects() async {
    // No sample projects
    return [];
  }

  // Get project by ID - returns null since there are no sample projects
  Future<Project?> getProjectById(String id) async {
    return null;
  }

  // Create a new project (implementation kept for future use)
  Future<Project> createProject(String title) async {
    final newProject = Project(
      id: 'project_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      documents: [],
      mainDocument: null,
    );

    return newProject;
  }

  // Add a document to a project (implementation kept for future use)
  Future<void> addDocumentToProject(String projectId, Document document) async {
    // No implementation needed
  }

  // Delete a project by its ID
  Future<bool> deleteProject(String projectId) async {
    try {
      // In a real application, this would delete the project from a database
      // or perform other cleanup operations
      
      // For now, we'll just return success since the actual deletion
      // is handled by FileSystemService in the app_state.dart
      return true;
    } catch (e) {
      print('Error deleting project: $e');
      return false;
    }
  }

  // Set main document for a project (implementation kept for future use)
  Future<void> setMainDocument(String projectId, String documentId) async {
    // No implementation needed
  }
} 