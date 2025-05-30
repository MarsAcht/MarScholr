import 'dart:math';
import 'package:flutter/foundation.dart';

/// Result of a PDF compilation
class CompilationResult {
  final bool success;
  final String? pdfPath;
  final String? errorMessage;
  final DateTime timestamp;

  CompilationResult({
    required this.success,
    this.pdfPath,
    this.errorMessage,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// A service that handles LaTeX to PDF compilation
/// This is a fake implementation for demonstration purposes
class PdfCompilationService {
  // Singleton pattern
  static final PdfCompilationService _instance = PdfCompilationService._internal();
  factory PdfCompilationService() => _instance;
  PdfCompilationService._internal();

  // Keep track of the last compilation result
  CompilationResult? _lastCompilationResult;
  CompilationResult? get lastCompilationResult => _lastCompilationResult;

  // Base PDF path - we only have one example PDF
  final String _basePdfPath = 'assets/pdfs/example.pdf';

  // Simulate a random compilation time between 500ms and 2000ms
  Future<void> _simulateCompilationDelay() async {
    final delay = 500 + Random().nextInt(1500);
    await Future.delayed(Duration(milliseconds: delay));
  }

  /// Compile LaTeX to PDF
  /// 
  /// [projectPath] The path to the project directory
  /// [texFilePath] The path to the main .tex file
  /// [content] The content of the .tex file
  /// 
  /// Returns a [CompilationResult] with the compilation status and PDF path
  Future<CompilationResult> compile({
    required String projectPath,
    required String texFilePath,
    required String content,
  }) async {
    debugPrint('Compiling LaTeX file: $texFilePath');
    
    // Simulate compilation delay
    await _simulateCompilationDelay();
    
    // Simulate a 90% success rate
    final bool success = Random().nextDouble() < 0.9;
    
    if (success) {
      // Use the existing PDF but add a timestamp parameter to force refresh
      // This simulates a new PDF being generated without needing multiple files
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final pdfPath = '$_basePdfPath?t=$timestamp';
      
      final result = CompilationResult(
        success: true,
        pdfPath: pdfPath,
        timestamp: DateTime.now(),
      );
      
      _lastCompilationResult = result;
      debugPrint('Compilation successful: ${result.pdfPath}');
      return result;
    } else {
      // Simulate a compilation error
      final errorMessage = 'Fake compilation error: ${_generateRandomError()}';
      
      final result = CompilationResult(
        success: false,
        errorMessage: errorMessage,
        timestamp: DateTime.now(),
      );
      
      _lastCompilationResult = result;
      debugPrint('Compilation failed: ${result.errorMessage}');
      return result;
    }
  }
  
  /// Generate a random LaTeX error message for simulation
  String _generateRandomError() {
    final errors = [
      'Undefined control sequence \\somecommand',
      'Missing } inserted',
      'File not found: bibliography.bib',
      'Missing \\begin{document}',
      'Misplaced alignment tab character &',
      'Math formula expected: \\end{equation}',
    ];
    
    return errors[Random().nextInt(errors.length)];
  }
  
  /// Clear the last compilation result
  void clearLastResult() {
    _lastCompilationResult = null;
  }
}
