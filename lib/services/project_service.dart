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
  Future<Project> createProject(String title, String description) async {
    final newProject = Project(
      id: 'project_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: description,
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      author: 'User',
      color: AppTheme.accent,
      documents: [],
      mainDocument: null,
    );

    return newProject;
  }

  // Add a document to a project (implementation kept for future use)
  Future<void> addDocumentToProject(String projectId, Document document) async {
    // No implementation needed
  }

  // Delete a project (implementation kept for future use)
  Future<void> deleteProject(String projectId) async {
    // No implementation needed
  }

  // Set main document for a project (implementation kept for future use)
  Future<void> setMainDocument(String projectId, String documentId) async {
    // No implementation needed
  }
} 