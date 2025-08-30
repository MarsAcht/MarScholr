/// Represents a node in the file tree
class FileTreeNode {
  FileTreeNode({
    required this.name,
    required this.path,
    required this.isDirectory,
    List<FileTreeNode>? children,
  }) : children = children ?? [];

  final String name;
  final String path;
  final bool isDirectory;
  final List<FileTreeNode> children;
  FileTreeNode? parent;

  void addChild(FileTreeNode child) {
    children.add(child);
    child.parent = this;
  }
  
  bool get hasChildren => children.isNotEmpty;
  
  @override
  String toString() => 'FileTreeNode(name: $name, path: $path, isDirectory: $isDirectory)';
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FileTreeNode && other.path == path;
  }
  
  @override
  int get hashCode => path.hashCode;
}

