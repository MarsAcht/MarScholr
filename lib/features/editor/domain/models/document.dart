class GeneralFile {
  final String content;
  final String fileType;

  GeneralFile({
    required this.content,
    required this.fileType,
  });
}

class Document {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime lastModified;
  final GeneralFile file;
  final String filename;

  Document({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.lastModified,
    required this.file,
    required this.filename,
  });
} 

