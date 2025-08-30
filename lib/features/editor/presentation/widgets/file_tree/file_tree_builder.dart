import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:app/features/projects/application/services/file_operations_service.dart';
import 'package:app/features/projects/data/repositories/file_system_repository.dart';
import 'file_tree_node.dart';

class FileTreeBuilder {
  final FileSystemRepository _repository;
  
  FileTreeBuilder(this._repository);
  
  FileSystemRepository get repository => _repository;
  
  Future<FileTreeNode> buildProjectTree(String projectPath, {String searchQuery = ''}) async {
    final root = FileTreeNode(
      name: path.basename(projectPath),
      path: projectPath,
      isDirectory: true,
    );
    
    final existsResult = await _repository.exists(projectPath);
    if (existsResult.isFailure || !existsResult.data!) {
      return root;
    }
    
    await _buildTreeRecursively(root, searchQuery: searchQuery);
    return root;
  }
  
  Future<void> _buildTreeRecursively(FileTreeNode parent, {String searchQuery = ''}) async {
    final listResult = await _repository.listDirectory(parent.path);
    if (listResult.isFailure) {
      return;
    }
    
    final entities = listResult.data!;
    
    // Separate directories and files
    final directories = entities.whereType<Directory>().toList();
    final files = entities
        .whereType<File>()
        .where((file) => _isSupportedFile(file.path))
        .toList();
    
    // Sort directories and files alphabetically
    directories.sort((a, b) => path.basename(a.path).toLowerCase()
        .compareTo(path.basename(b.path).toLowerCase()));
    files.sort((a, b) => path.basename(a.path).toLowerCase()
        .compareTo(path.basename(b.path).toLowerCase()));
    
    // Add directories first
    for (final dir in directories) {
      final dirName = path.basename(dir.path);
      final dirNode = FileTreeNode(
        name: dirName,
        path: dir.path,
        isDirectory: true,
      );
      parent.addChild(dirNode);
      
      // Recursively build subdirectories
      await _buildTreeRecursively(dirNode, searchQuery: searchQuery);
    }
    
    // Add files
    for (final file in files) {
      final fileName = path.basename(file.path);
      
      // Apply search filter
      if (searchQuery.isNotEmpty && 
          !fileName.toLowerCase().contains(searchQuery.toLowerCase())) {
        continue;
      }
      
      final fileNode = FileTreeNode(
        name: fileName,
        path: file.path,
        isDirectory: false,
      );
      parent.addChild(fileNode);
    }
  }
  
  bool _isSupportedFile(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return FileOperationsService.supportedFileExtensions.contains(extension);
  }
}
