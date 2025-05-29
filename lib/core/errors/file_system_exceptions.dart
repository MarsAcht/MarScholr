/// Custom exceptions for file system operations
abstract class FileSystemException implements Exception {
  final String message;
  final String? path;
  
  const FileSystemException(this.message, {this.path});
  
  @override
  String toString() => path != null ? '$message: $path' : message;
}

class PathNotFoundException extends FileSystemException {
  const PathNotFoundException(String path) 
      : super('Path not found', path: path);
}

class AccessDeniedException extends FileSystemException {
  const AccessDeniedException(String path) 
      : super('Access denied', path: path);
}

class FileAlreadyExistsException extends FileSystemException {
  const FileAlreadyExistsException(String path) 
      : super('File already exists', path: path);
}

class InvalidFileTypeException extends FileSystemException {
  const InvalidFileTypeException(String fileType) 
      : super('Unsupported file type: $fileType');
}

class FileOperationException extends FileSystemException {
  const FileOperationException(String message, {String? path}) 
      : super(message, path: path);
}