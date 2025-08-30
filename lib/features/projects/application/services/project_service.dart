import 'package:app/features/projects/domain/models/project.dart';
import 'package:app/features/editor/domain/models/document.dart';
import 'package:app/features/projects/application/services/file_operations_service.dart';
import 'package:app/features/projects/data/repositories/file_system_repository.dart';

class ProjectService {
  late final FileOperationsService _fileOpsService;
  
  ProjectService() {
    _fileOpsService = FileOperationsService(LocalFileSystemRepository());
  }

  // Get all projects from app directories
  Future<List<Project>> getProjects() async {
    final result = await _fileOpsService.getProjects();
    return result.data ?? [];
  }

  // Get project by ID
  Future<Project?> getProjectById(String id) async {
    final projects = await getProjects();
    for (final project in projects) {
      if (project.id == id) {
        return project;
      }
    }
    return null;
  }

  // Create a new project in app directories
  Future<Project?> createProject(String title) async {
    final rootPathResult = await _fileOpsService.getProjectsRootPath();
    if (rootPathResult.isFailure || rootPathResult.data == null) {
      return null;
    }

    final result = await _fileOpsService.createProject(title, rootPathResult.data!);
    return result.data;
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
      // Handle error properly - could log with flutter's debugPrint
      return false;
    }
  }

  // Set main document for a project (implementation kept for future use)
  Future<void> setMainDocument(String projectId, String documentId) async {
    // No implementation needed
  }
} 
