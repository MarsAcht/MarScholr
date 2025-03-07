import 'dart:io';
import 'package:flutter/material.dart';
// 移除未使用的导入，path_provider 实际上在其他地方可能会用到，但为了修复警告先移除
// import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/project.dart';
import '../models/document.dart';

class FileSystemService {
  // 单例模式
  static final FileSystemService _instance = FileSystemService._internal();
  factory FileSystemService() => _instance;
  FileSystemService._internal();

  // 用户选择的项目根目录
  String? _projectsRootPath;
  
  // 获取项目根目录
  Future<String?> getProjectsRootPath() async {
    if (_projectsRootPath != null) {
      return _projectsRootPath;
    }
    
    final prefs = await SharedPreferences.getInstance();
    _projectsRootPath = prefs.getString('projects_root_path');
    return _projectsRootPath;
  }
  
  // 设置项目根目录
  Future<void> setProjectsRootPath(String path) async {
    _projectsRootPath = path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('projects_root_path', path);
  }
  
  // 检查路径是否存在
  Future<bool> pathExists(String path) async {
    return await Directory(path).exists();
  }
  
  // 获取所有项目
  Future<List<Project>> getProjects() async {
    final rootPath = await getProjectsRootPath();
    if (rootPath == null || !(await pathExists(rootPath))) {
      return [];
    }
    
    final List<Project> projects = [];
    final rootDir = Directory(rootPath);
    final entities = await rootDir.list().toList();
    
    // 筛选出目录（每个目录作为一个项目）
    final dirs = entities.whereType<Directory>().toList();
    
    for (var dir in dirs) {
      final dirName = path.basename(dir.path);
      
      // 检查目录中的文件
      final files = await dir.list().where((entity) => 
        entity is File && entity.path.toLowerCase().endsWith('.tex')
      ).toList();
      
      // 如果目录中有.tex文件，则视为有效项目
      if (files.isNotEmpty) {
        final projectInfo = await _getProjectInfo(dir.path);
        final lastModified = await _getLatestModificationDate(dir.path);
        
        final documents = await _getProjectDocuments(dir.path);
        
        projects.add(Project(
          id: dir.path,  // 使用路径作为ID
          title: projectInfo['title'] ?? dirName,
          description: projectInfo['description'] ?? 'LaTeX Project',
          createdAt: projectInfo['createdAt'] ?? lastModified,
          lastModified: lastModified,
          author: projectInfo['author'] ?? 'User',
          color: Colors.primaries[projects.length % Colors.primaries.length],
          documents: documents,
          mainDocument: files.isNotEmpty ? files.first.path : null,
        ));
      }
    }
    
    return projects;
  }
  
  // 获取项目信息（从项目目录下的info.txt文件或推断）
  Future<Map<String, dynamic>> _getProjectInfo(String projectPath) async {
    final infoFile = File(path.join(projectPath, 'info.txt'));
    
    if (await infoFile.exists()) {
      try {
        final content = await infoFile.readAsString();
        final lines = content.split('\n');
        final info = <String, dynamic>{};
        
        for (var line in lines) {
          final parts = line.split(':');
          if (parts.length >= 2) {
            final key = parts[0].trim();
            final value = parts.sublist(1).join(':').trim();
            
            if (key == 'title') {
              info['title'] = value;
            }
            else if (key == 'description') {
              info['description'] = value;
            }
            else if (key == 'author') {
              info['author'] = value;
            }
            else if (key == 'createdAt') {
              try {
                info['createdAt'] = DateTime.parse(value);
              } catch (e) {
                // 无法解析日期
              }
            }
          }
        }
        
        return info;
      } catch (e) {
        // 文件读取错误，返回空信息
      }
    }
    
    // 默认返回空信息
    return {};
  }
  
  // 获取目录中最新修改日期
  Future<DateTime> _getLatestModificationDate(String dirPath) async {
    DateTime latestDate = DateTime(1970);
    
    final dir = Directory(dirPath);
    final entities = await dir.list(recursive: true).toList();
    
    for (var entity in entities) {
      if (entity is File) {
        final stat = await entity.stat();
        if (stat.modified.isAfter(latestDate)) {
          latestDate = stat.modified;
        }
      }
    }
    
    return latestDate.isAfter(DateTime(1980)) ? latestDate : DateTime.now();
  }
  
  // 获取项目中的所有文档
  Future<List<Document>> _getProjectDocuments(String projectPath) async {
    final List<Document> documents = [];
    final dir = Directory(projectPath);
    final files = await dir.list(recursive: true)
      .where((entity) => entity is File && entity.path.toLowerCase().endsWith('.tex'))
      .toList();
    
    // 分组文件到文档
    final Map<String, List<File>> documentGroups = {};
    
    for (var entity in files) {
      if (entity is File) {
        final filePath = entity.path;
        final relativePath = path.relative(filePath, from: projectPath);
        final documentPath = path.dirname(relativePath);
        
        if (!documentGroups.containsKey(documentPath)) {
          documentGroups[documentPath] = [];
        }
        documentGroups[documentPath]!.add(entity);
      }
    }
    
    // 为每组文件创建文档
    int i = 0;
    for (var entry in documentGroups.entries) {
      final documentPath = entry.key;
      final documentFiles = entry.value;
      
      final texFiles = await Future.wait(documentFiles.map((file) async {
        final content = await file.readAsString();
        final stat = await file.stat();
        
        return TexFile(
          name: path.basename(file.path),
          content: content,
          lastModified: stat.modified,
        );
      }));
      
      // 确定主文件（通常是main.tex或内容包含documentclass的文件）
      String? mainFile;
      for (var file in documentFiles) {
        final fileName = path.basename(file.path);
        if (fileName.toLowerCase() == 'main.tex') {
          mainFile = fileName;
          break;
        }
      }
      
      if (mainFile == null && documentFiles.isNotEmpty) {
        mainFile = path.basename(documentFiles.first.path);
      }
      
      final documentTitle = documentPath == '.' 
          ? path.basename(projectPath) 
          : path.basename(documentPath);
          
      final lastModified = await _getLatestModificationDate(path.join(projectPath, documentPath));
      
      documents.add(Document(
        id: path.join(projectPath, documentPath),
        title: documentTitle,
        description: 'LaTeX Document',
        createdAt: lastModified,
        lastModified: lastModified,
        author: 'User',
        color: Colors.primaries[i % Colors.primaries.length],
        files: texFiles,
        mainFile: mainFile,
        category: 'Document',
      ));
      
      i++;
    }
    
    return documents;
  }
  
  // 读取文件内容
  Future<String> readFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        return await file.readAsString();
      }
    } catch (e) {
      print('Error reading file: $e');
    }
    return '';
  }
  
  // 写入文件内容
  Future<bool> writeFile(String filePath, String content) async {
    try {
      final file = File(filePath);
      await file.writeAsString(content);
      return true;
    } catch (e) {
      print('Error writing file: $e');
      return false;
    }
  }
  
  // 创建新项目
  Future<Project?> createProject(String projectName, String rootPath) async {
    try {
      final projectPath = path.join(rootPath, projectName);
      final dir = Directory(projectPath);
      
      if (await dir.exists()) {
        // 项目已存在
        return null;
      }
      
      // 创建项目目录
      await dir.create();
      
      // 创建主文件
      final mainFile = File(path.join(projectPath, 'main.tex'));
      await mainFile.writeAsString('''\\documentclass{article}
\\title{$projectName}
\\author{User}
\\date{\\today}

\\begin{document}
\\maketitle

Hello, this is a new LaTeX document!

\\end{document}
''');

      // 创建项目信息文件
      final infoFile = File(path.join(projectPath, 'info.txt'));
      final now = DateTime.now();
      await infoFile.writeAsString('''title: $projectName
description: A LaTeX project
author: User
createdAt: ${now.toIso8601String()}
''');

      // 返回新项目
      return Project(
        id: projectPath,
        title: projectName,
        description: 'A LaTeX project',
        createdAt: now,
        lastModified: now,
        author: 'User',
        color: Colors.blue,
        documents: [
          Document(
            id: projectPath,
            title: projectName,
            description: 'Main document',
            createdAt: now,
            lastModified: now,
            author: 'User',
            color: Colors.blue,
            files: [
              TexFile(
                name: 'main.tex',
                content: await mainFile.readAsString(),
                lastModified: now,
              ),
            ],
            mainFile: 'main.tex',
            category: 'Document',
          )
        ],
        mainDocument: projectPath,
      );
    } catch (e) {
      print('Error creating project: $e');
      return null;
    }
  }
  
  // 创建新文档
  Future<Document?> createDocument(String projectPath, String documentName) async {
    try {
      final documentFilePath = path.join(projectPath, '$documentName.tex');
      final file = File(documentFilePath);
      
      if (await file.exists()) {
        // 文件已存在
        return null;
      }
      
      // 创建文件
      final now = DateTime.now();
      await file.writeAsString('''\\documentclass{article}
\\title{$documentName}
\\author{User}
\\date{\\today}

\\begin{document}
\\maketitle

This is a new document in your LaTeX project.

\\end{document}
''');

      // 返回新文档
      return Document(
        id: documentFilePath,
        title: documentName,
        description: 'LaTeX Document',
        createdAt: now,
        lastModified: now,
        author: 'User',
        color: Colors.green,
        files: [
          TexFile(
            name: '$documentName.tex',
            content: await file.readAsString(),
            lastModified: now,
          ),
        ],
        mainFile: '$documentName.tex',
        category: 'Document',
      );
    } catch (e) {
      print('Error creating document: $e');
      return null;
    }
  }
} 