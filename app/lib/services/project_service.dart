import 'dart:math';
import 'package:flutter/material.dart';
import '../models/project.dart';
import '../models/document.dart';
import 'document_service.dart';

class ProjectService {
  final DocumentService _documentService = DocumentService();
  final List<Project> _mockProjects = [];
  final Random _random = Random();

  ProjectService() {
    _initMockProjects();
  }

  // Initialize with some mock projects for demonstration
  void _initMockProjects() {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
    ];

    for (int i = 1; i <= 5; i++) {
      _mockProjects.add(
        Project(
          id: 'project_$i',
          title: 'Project $i',
          description: 'This is a sample project $i with multiple LaTeX documents',
          createdAt: DateTime.now().subtract(Duration(days: _random.nextInt(30))),
          lastModified: DateTime.now().subtract(Duration(hours: _random.nextInt(24))),
          author: 'User',
          color: colors[_random.nextInt(colors.length)],
          documents: [],
          mainDocument: null,
        ),
      );
    }

    // Populate each project with documents
    _populateProjectsWithDocuments();
  }

  // Add mock documents to each project
  Future<void> _populateProjectsWithDocuments() async {
    final allDocuments = await _documentService.getDocuments();
    
    // Distribute documents among projects
    for (int i = 0; i < allDocuments.length; i++) {
      final projectIndex = i % _mockProjects.length;
      final project = _mockProjects[projectIndex];
      
      // Create a new project with updated documents list
      final updatedDocuments = List<Document>.from(project.documents)..add(allDocuments[i]);
      
      // Update the project with the new documents list
      _mockProjects[projectIndex] = Project(
        id: project.id,
        title: project.title,
        description: project.description,
        createdAt: project.createdAt,
        lastModified: project.lastModified,
        author: project.author,
        color: project.color,
        documents: updatedDocuments,
        mainDocument: project.mainDocument ?? (updatedDocuments.isNotEmpty ? updatedDocuments[0].id : null),
      );
    }
  }

  // Get all projects
  Future<List<Project>> getProjects() async {
    // In a real implementation, this would fetch from a database
    return Future.delayed(const Duration(milliseconds: 300), () => _mockProjects);
  }

  // Get project by ID
  Future<Project?> getProjectById(String id) async {
    // In a real implementation, this would fetch from a database
    return Future.delayed(
      const Duration(milliseconds: 100),
      () => _mockProjects.firstWhere(
        (project) => project.id == id,
        orElse: () => throw Exception('Project not found'),
      ),
    );
  }

  // Create a new project
  Future<Project> createProject(String title, String description) async {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
    ];

    final newProject = Project(
      id: 'project_${_mockProjects.length + 1}',
      title: title,
      description: description,
      createdAt: DateTime.now(),
      lastModified: DateTime.now(),
      author: 'User',
      color: colors[_random.nextInt(colors.length)],
      documents: [],
      mainDocument: null,
    );

    _mockProjects.add(newProject);
    return newProject;
  }

  // Add a document to a project
  Future<void> addDocumentToProject(String projectId, Document document) async {
    final projectIndex = _mockProjects.indexWhere((p) => p.id == projectId);
    
    if (projectIndex == -1) {
      throw Exception('Project not found');
    }
    
    final project = _mockProjects[projectIndex];
    final updatedDocuments = List<Document>.from(project.documents)..add(document);
    
    _mockProjects[projectIndex] = Project(
      id: project.id,
      title: project.title,
      description: project.description,
      createdAt: project.createdAt,
      lastModified: DateTime.now(), // Update last modified time
      author: project.author,
      color: project.color,
      documents: updatedDocuments,
      mainDocument: project.mainDocument ?? document.id, // Set as main if none exists
    );
  }

  // Delete a project
  Future<void> deleteProject(String projectId) async {
    _mockProjects.removeWhere((project) => project.id == projectId);
  }

  // Set main document for a project
  Future<void> setMainDocument(String projectId, String documentId) async {
    final projectIndex = _mockProjects.indexWhere((p) => p.id == projectId);
    
    if (projectIndex == -1) {
      throw Exception('Project not found');
    }
    
    final project = _mockProjects[projectIndex];
    
    _mockProjects[projectIndex] = Project(
      id: project.id,
      title: project.title,
      description: project.description,
      createdAt: project.createdAt,
      lastModified: DateTime.now(),
      author: project.author,
      color: project.color,
      documents: project.documents,
      mainDocument: documentId,
    );
  }
} 