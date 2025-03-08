import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import '../models/project.dart';
import '../models/document.dart';
import '../services/file_system_service.dart';

class FileSelector extends StatefulWidget {
  final Project project;
  final Function(Document, String) onFileSelected;
  
  const FileSelector({
    Key? key,
    required this.project,
    required this.onFileSelected,
  }) : super(key: key);

  @override
  State<FileSelector> createState() => _FileSelectorState();
}

class _FileSelectorState extends State<FileSelector> {
  final FileSystemService _fileSystemService = FileSystemService();
  late Future<List<FileSystemEntity>> _filesFuture;
  String? _selectedDocumentId;
  String? _selectedFileName;
  
  @override
  void initState() {
    super.initState();
    _refreshFiles();
  }
  
  void _refreshFiles() {
    _filesFuture = _getAllProjectFiles();
  }
  
  Future<List<FileSystemEntity>> _getAllProjectFiles() async {
    final projectDir = Directory(widget.project.id);
    if (await projectDir.exists()) {
      return projectDir.list(recursive: true).where(
        (entity) => entity is File && path.extension(entity.path).toLowerCase() == '.tex'
      ).toList();
    }
    return [];
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).dividerColor,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 项目标题
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.project.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.project.description,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          // 搜索框
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search files',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: (value) {
                // TODO: 实现搜索功能
                setState(() {
                  _refreshFiles();
                });
              },
            ),
          ),
          
          // 文件列表
          Expanded(
            child: FutureBuilder<List<FileSystemEntity>>(
              future: _filesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  );
                }
                
                final files = snapshot.data ?? [];
                if (files.isEmpty) {
                  return const Center(
                    child: Text('No .tex files found'),
                  );
                }
                
                // 按目录分组文件
                final Map<String, List<File>> groupedFiles = {};
                for (var entity in files) {
                  if (entity is File) {
                    final relativePath = path.relative(path.dirname(entity.path), from: widget.project.id);
                    if (!groupedFiles.containsKey(relativePath)) {
                      groupedFiles[relativePath] = [];
                    }
                    groupedFiles[relativePath]!.add(entity);
                  }
                }
                
                // 按目录和文件显示树形结构
                return ListView.builder(
                  itemCount: groupedFiles.length,
                  itemBuilder: (context, index) {
                    final dirPath = groupedFiles.keys.elementAt(index);
                    final dirFiles = groupedFiles[dirPath]!;
                    
                    final isRootDir = dirPath == '.';
                    final displayDirName = isRootDir 
                        ? 'Root' 
                        : path.basename(dirPath);
                    
                    return ExpansionTile(
                      initiallyExpanded: true,
                      title: Text(
                        displayDirName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      leading: const Icon(Icons.folder),
                      children: dirFiles.map((file) {
                        final fileName = path.basename(file.path);
                        final isSelected = _selectedDocumentId == dirPath && 
                                          _selectedFileName == fileName;
                        
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.description,
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
                          ),
                          title: Text(fileName),
                          selected: isSelected,
                          onTap: () async {
                            // Create document ID - use the full file path instead of just the directory
                            // This will make it easier to load the file content
                            final documentId = file.path;
                            
                            // 如果能在项目文档中找到，就直接使用
                            Document? document;
                            for (var doc in widget.project.documents) {
                              // Check if any document ID matches this file
                              if (doc.id == file.path || 
                                  (doc.id == path.dirname(file.path) && 
                                   doc.files.any((f) => f.name == fileName))) {
                                document = doc;
                                break;
                              }
                            }
                            
                            // 如果找不到，创建一个临时文档对象
                            if (document == null) {
                              final content = await _fileSystemService.readFile(file.path);
                              final stat = await file.stat();
                              
                              document = Document(
                                id: file.path, // Use full file path as document ID
                                title: path.basenameWithoutExtension(fileName),
                                description: 'LaTeX Document',
                                createdAt: stat.changed,
                                lastModified: stat.modified,
                                author: 'User',
                                color: Colors.blue,
                                files: [
                                  TexFile(
                                    name: fileName,
                                    content: content,
                                    lastModified: stat.modified,
                                  ),
                                ],
                                mainFile: fileName,
                                category: 'Document',
                              );
                            }
                            
                            setState(() {
                              _selectedDocumentId = dirPath;
                              _selectedFileName = fileName;
                            });
                            
                            // Debug info
                            print('Selected file: ${file.path}');
                            print('Document ID: ${document.id}');
                            print('File name: $fileName');
                            
                            widget.onFileSelected(document, fileName);
                          },
                        );
                      }).toList(),
                    );
                  },
                );
              },
            ),
          ),
          
          // 底部按钮
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('New File'),
                  onPressed: () {
                    // TODO: 实现新建文件功能
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('New LaTeX File'),
                        content: TextField(
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: 'Enter file name (without .tex)',
                            labelText: 'File Name',
                          ),
                          onSubmitted: (value) async {
                            if (value.isNotEmpty) {
                              final document = await _fileSystemService.createDocument(
                                widget.project.id, 
                                value,
                              );
                              
                              if (document != null && context.mounted) {
                                widget.onFileSelected(document, '${value}.tex');
                                setState(() {
                                  _refreshFiles();
                                  _selectedDocumentId = '.';
                                  _selectedFileName = '${value}.tex';
                                });
                                Navigator.of(context).pop();
                              }
                            }
                          },
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () {
                              // Handle creation in onSubmitted
                            },
                            child: const Text('Create'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                  onPressed: () {
                    setState(() {
                      _refreshFiles();
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 