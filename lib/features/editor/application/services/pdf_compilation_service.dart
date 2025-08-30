import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_js/flutter_js.dart';
import 'package:path/path.dart' as path;
import 'package:app/core/services/app_directories_service.dart';

/// Result of a PDF compilation
class CompilationResult {
  final bool success;
  final String? pdfPath;
  final String? errorMessage;
  final DateTime timestamp;
  final bool pdfWasUpdated;

  CompilationResult({
    required this.success,
    this.pdfPath,
    this.errorMessage,
    DateTime? timestamp,
    this.pdfWasUpdated = true,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Service that handles LaTeX to PDF compilation using WebAssembly PDFTeX
/// Each instance provides isolated compilation environment for individual projects
class PdfCompilationService {
  // Each editor gets its own service instance for project isolation
  PdfCompilationService();

  final AppDirectoriesService _appDirs = AppDirectoriesService();
  final Map<String, CompilationResult> _compilationResults = {};
  final Map<String, DateTime> _pdfTimestamps = {};

  CompilationResult? _lastCompilationResult;
  CompilationResult? get lastCompilationResult => _lastCompilationResult;

  CompilationResult? getResultForProject(String projectPath) => _compilationResults[projectPath];
  DateTime? getPdfTimestamp(String projectPath) => _pdfTimestamps[projectPath];

  void clearLastResult() => _lastCompilationResult = null;
  void clearPdfTimestamp(String projectPath) => _pdfTimestamps.remove(projectPath);

  /// Compile LaTeX to PDF
  /// Finds and compiles the appropriate .tex file based on project structure
  /// 
  /// [projectPath] - The path to the project directory
  /// [texFilePath] - The path to the file that was saved
  /// [content] - The content of the saved file
  Future<CompilationResult> compile({
    required String projectPath,
    required String texFilePath,
    required String content,
  }) async {
    debugPrint('🔄 Starting compilation for project: $projectPath');
    debugPrint('🔄 Triggered by file: $texFilePath');

    // Validate project path
    if (!await _appDirs.isPathAllowed(projectPath)) {
      return _createErrorResult(projectPath, "Project path is outside allowed app directories");
    }

    try {
      // Determine which .tex file to compile
      final texFileToCompile = await _findTexFileToCompile(projectPath, texFilePath);
      if (texFileToCompile == null) {
        return _createErrorResult(projectPath, "No suitable .tex file found for compilation");
      }
      
      debugPrint('📄 Compiling file: ${texFileToCompile.path}');
      debugPrint('📁 Project path: $projectPath');
      
      // Ensure the file exists and is readable
      if (!await texFileToCompile.file.exists()) {
        return _createErrorResult(projectPath, "Target .tex file not found: ${texFileToCompile.path}");
      }
      
      final expectedPdfPath = "${path.dirname(texFileToCompile.path)}/${texFileToCompile.nameWithoutExt}.pdf";
      debugPrint('📄 Expected PDF output: $expectedPdfPath');
      
      // Read the actual content of the .tex file
      final texContent = await texFileToCompile.file.readAsString();
      
      // Get previous PDF info for comparison
      final previousPdfInfo = await _getPreviousPdfInfo(expectedPdfPath);
      
      // Initialize and prepare compilation environment with isolated JS runtime
      final texEngine = WasmPDFTeX();
      await texEngine.init();
      await _prepareFreshEnvironment(texEngine, projectPath, texFileToCompile.nameWithoutExt, texContent);

      // Compile
      const jsWorkDir = "/project";
      final relativePath = path.relative(texFileToCompile.path, from: projectPath);
      final jsTexPath = "$jsWorkDir/$relativePath";
      
      debugPrint('🔄 Compiling JavaScript path: $jsTexPath');
      final compilationSuccess = await texEngine.compile(jsTexPath);
      
      if (!compilationSuccess) {
        return _createErrorResult(projectPath, "PDFTeX compilation process failed");
      }
      
      // Wait for compilation to complete with longer timeout for complex documents
      await Future.delayed(Duration(milliseconds: 3000));

      // Find and retrieve PDF
      final actualPdfPath = await _findCompiledPdf(texEngine, jsWorkDir, texFileToCompile.nameWithoutExt);
      if (actualPdfPath == null) {
        // Try to get compilation logs for debugging
        final logContent = await _getCompilationLog(texEngine, jsWorkDir, texFileToCompile.nameWithoutExt);
        final errorMsg = "Compilation did not produce a PDF file${logContent.isNotEmpty ? '. Log: $logContent' : ''}";
        return _createErrorResult(projectPath, errorMsg);
      }

      // Save PDF and verify it was updated
      final pdfWasUpdated = await _savePdfAndVerifyUpdate(
        texEngine, actualPdfPath, expectedPdfPath, previousPdfInfo
      );

      final result = CompilationResult(
        success: true,
        pdfPath: expectedPdfPath,
        pdfWasUpdated: pdfWasUpdated,
      );
      
      _lastCompilationResult = result;
      _compilationResults[projectPath] = result;
      _pdfTimestamps[projectPath] = DateTime.now();
      
      debugPrint('✅ Compilation successful: ${path.basename(expectedPdfPath)} (triggered by ${path.basename(texFilePath)})');
      return result;
      
    } catch (e) {
      debugPrint('❌ Compilation failed: $e');
      return _createErrorResult(projectPath, "Compilation error: $e");
    }
  }

  /// Find the appropriate .tex file to compile
  Future<({String path, String nameWithoutExt, File file})?> _findTexFileToCompile(String projectPath, String triggeredByPath) async {
    // First, check if the triggered file is a .tex file
    if (path.extension(triggeredByPath).toLowerCase() == '.tex') {
      final file = File(triggeredByPath);
      if (await file.exists()) {
        return (
          path: triggeredByPath,
          nameWithoutExt: path.basenameWithoutExtension(triggeredByPath),
          file: file
        );
      }
    }
    
    // Look for main.tex in the project root
    final mainTexPath = path.join(projectPath, 'main.tex');
    final mainTexFile = File(mainTexPath);
    if (await mainTexFile.exists()) {
      return (
        path: mainTexPath,
        nameWithoutExt: 'main',
        file: mainTexFile
      );
    }
    
    // Look for any .tex file in the project directory
    try {
      final projectDir = Directory(projectPath);
      await for (final entity in projectDir.list()) {
        if (entity is File && path.extension(entity.path).toLowerCase() == '.tex') {
          return (
            path: entity.path,
            nameWithoutExt: path.basenameWithoutExtension(entity.path),
            file: entity
          );
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error searching for .tex files: $e');
    }
    
    return null;
  }

  /// Get compilation log for debugging
  Future<String> _getCompilationLog(WasmPDFTeX texEngine, String jsWorkDir, String baseName) async {
    try {
      final logPath = "$jsWorkDir/$baseName.log";
      final logExists = texEngine.eval("""
        (function() {
          try {
            return g.stat('$logPath') !== null;
          } catch(e) {
            return false;
          }
        })();
      """);
      
      if (logExists.stringResult.trim().toLowerCase() == "true") {
        final logResult = await texEngine.readFileBase64Async(logPath);
        if (logResult != null && logResult.stringResult.isNotEmpty) {
          final logBytes = base64Decode(logResult.stringResult);
          final logContent = utf8.decode(logBytes);
          // Return last few lines of the log for debugging
          final lines = logContent.split('\n');
          final lastLines = lines.length > 10 ? lines.sublist(lines.length - 10) : lines;
          return lastLines.join('\n');
        }
      }
    } catch (e) {
      debugPrint('⚠️ Could not read compilation log: $e');
    }
    return '';
  }

  /// Get previous PDF information for comparison
  Future<({DateTime? time, int? size})?> _getPreviousPdfInfo(String pdfPath) async {
    try {
      final file = File(pdfPath);
      if (await file.exists()) {
        final stat = await file.stat();
        return (time: stat.modified, size: stat.size);
      }
    } catch (e) {
      debugPrint('⚠️ Could not check previous PDF: $e');
    }
    return null;
  }

  /// Prepare fresh compilation environment
  Future<void> _prepareFreshEnvironment(
    WasmPDFTeX texEngine, 
    String projectPath, 
    String mainTexName, 
    String mainTexContent
  ) async {
    const jsWorkDir = "/project";
    
    // Clear all caches
    await texEngine.clearJsWorkDirectory(jsWorkDir);
    await _clearProjectCacheFiles(projectPath, mainTexName);
    _compilationResults.remove(projectPath);
    _pdfTimestamps.remove(projectPath);

    // Setup fresh environment - copy all project files
    await texEngine.copyDirectoryToJs(projectPath, jsWorkDir);
    
    // Ensure main.tex has the latest content from disk
    await texEngine.writeFileString("$jsWorkDir/$mainTexName.tex", mainTexContent);
  }

  /// Find the compiled PDF in various possible locations
  Future<String?> _findCompiledPdf(WasmPDFTeX texEngine, String jsWorkDir, String mainTex) async {
    final possiblePaths = [
      "$jsWorkDir/$mainTex.pdf",
      "./$mainTex.pdf", 
      "$mainTex.pdf"
    ];
    
    for (final testPath in possiblePaths) {
      final exists = texEngine.eval("""
        (function() {
          try {
            return g.stat('$testPath') !== null;
          } catch(e) {
            return false;
          }
        })();
      """);
      
      if (exists.stringResult.trim().toLowerCase() == "true") {
        return testPath;
      }
    }
    return null;
  }

  /// Save PDF and verify it was actually updated
  Future<bool> _savePdfAndVerifyUpdate(
    WasmPDFTeX texEngine,
    String jsPdfPath,
    String localPdfPath,
    ({DateTime? time, int? size})? previousInfo,
  ) async {
    // Read PDF from JS environment
    final pdfBase64 = await texEngine.readFileBase64Async(jsPdfPath);
    if (pdfBase64 == null || pdfBase64.stringResult.isEmpty) {
      throw Exception("Failed to read compiled PDF data");
    }

    // Save to local file
    final pdfBytes = base64Decode(pdfBase64.stringResult);
    final file = File(localPdfPath);
    await file.writeAsBytes(pdfBytes);

    // Verify update
    final newStat = await file.stat();
    final newInfo = (time: newStat.modified, size: newStat.size);
    
    if (previousInfo != null) {
      final timeIsNewer = newInfo.time.isAfter(previousInfo.time!);
      final sizeChanged = newInfo.size != previousInfo.size;
      final wasUpdated = timeIsNewer || sizeChanged;
      
      if (!wasUpdated) {
        debugPrint('⚠️ PDF appears unchanged - may not reflect latest changes');
      }
      return wasUpdated;
    }
    return true;
  }

  /// Clear cached compilation files from project directory
  Future<void> _clearProjectCacheFiles(String projectPath, String mainTexName) async {
    final cacheExtensions = [
      'aux', 'log', 'fls', 'fdb_latexmk', 'synctex.gz', 'out', 'toc', 
      'bbl', 'blg', 'idx', 'ind', 'ilg', 'nav', 'snm', 'vrb', 'pdf'
    ];
    
    for (final ext in cacheExtensions) {
      final file = File('$projectPath/$mainTexName.$ext');
      if (await file.exists()) {
        await file.delete();
      }
    }
  }


  /// Create error result
  CompilationResult _createErrorResult(String projectPath, String errorMessage) {
    final result = CompilationResult(
      success: false,
      errorMessage: errorMessage,
      pdfWasUpdated: false,
    );
    _lastCompilationResult = result;
    _compilationResults[projectPath] = result;
    return result;
  }
}

/// WebAssembly PDFTeX compiler
class WasmPDFTeX {
  JavascriptRuntime? _jsRT;
  JavascriptRuntime get jsRT {
    if (_jsRT == null) throw StateError('WasmPDFTeX not initialized. Call init() first.');
    return _jsRT!;
  }

  Future<void> init() async {
    if (!_isFlutterJsSupported()) {
      throw Exception('PDF compilation not supported on this platform');
    }

    // Initialize JavaScript runtime with retries
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        await Future.delayed(Duration(milliseconds: 500 * attempt));
        final runtime = getJavascriptRuntime();
        
        // Test runtime
        if (runtime.evaluate('1 + 1').stringResult != '2') {
          throw Exception('JavaScript runtime test failed');
        }
        
        _jsRT = runtime;
        break;
      } catch (e) {
        if (attempt == 3) {
          throw Exception('Failed to initialize PDF compilation engine: $e');
        }
      }
    }

    // Load JavaScript libraries
    final libraries = ['assets/js/base64.js', 'assets/js/pre-pdftex.js', 'assets/js/pdftex-worker.js'];
    for (final lib in libraries) {
      final code = await rootBundle.loadString(lib);
      jsRT.evaluate(code);
    }

    await _preLoadTexLiveFiles();
  }

  bool _isFlutterJsSupported() {
    if (kIsWeb) return true;
    try {
      return Platform.isMacOS || Platform.isIOS || Platform.isAndroid || Platform.isWindows || Platform.isLinux;
    } catch (e) {
      return false;
    }
  }

  Future<void> _preLoadTexLiveFiles() async {
    final fileListString = await rootBundle.loadString("assets/texlive/texlive.lst");
    final lines = fileListString.split("\n").where((line) => line.trim().isNotEmpty);

    for (var line in lines) {
      line = line.trim();
      final lastSlash = line.lastIndexOf('/');
      if (lastSlash < 0) continue;

      final filename = line.substring(lastSlash + 1);
      final dirPath = line.substring(0, lastSlash);

      if (filename == '.') {
        jsRT.evaluate("try { e.FS_createPath('/','$dirPath',true,true); } catch(e) {}");
      } else {
        await _loadTexLiveFile(dirPath, filename);
      }
    }
  }

  Future<void> _loadTexLiveFile(String dirPath, String filename) async {
    try {
      final assetPath = 'assets/texlive$dirPath/$filename';
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List();
      final base64String = base64Encode(bytes);
      final escapedBase64 = jsonEncode(base64String);

      jsRT.evaluate("""
        try {
          e.FS_createPath('/','$dirPath',true,true);
          g.writeFile('$dirPath/$filename', new Uint8Array(Base64.decode($escapedBase64)), {encoding: 'binary'});
        } catch(e) {}
      """);
    } catch (e) {
      // Skip failed files
    }
  }

  JsEvalResult eval(String jsCode) => jsRT.evaluate(jsCode);

  Future<JsEvalResult?> readFileBase64Async(String path) async {
    try {
      final fileExists = await jsRT.evaluateAsync("""
        (function() {
          try {
            return g.stat('$path') !== null;
          } catch(e) {
            return false;
          }
        })();
      """);

      if (fileExists.stringResult.trim().toLowerCase() != "true") return null;

      return await jsRT.evaluateAsync("""
        (function() {
          try {
            const data = g.readFile('$path');
            return data ? Base64.encode(data) : null;
          } catch(e) {
            return null;
          }
        })();
      """);
    } catch (e) {
      return null;
    }
  }

  Future<void> writeFileString(String path, String data) async {
    final encoded = base64Encode(utf8.encode(data));
    final escaped = jsonEncode(encoded);
    final dir = path.substring(0, path.lastIndexOf('/'));

    if (dir.isNotEmpty) {
      await jsRT.evaluateAsync("""
        try {
          e.FS_createPath('/', '${dir.replaceFirst('/', '')}', true, true);
        } catch(e) {}
      """);
    }

    await jsRT.evaluateAsync("""
      try {
        g.writeFile('$path', new Uint8Array(Base64.decode($escaped)), {encoding: 'binary'});
      } catch(e) {}
    """);
  }

  Future<void> copyFileToJs(String filePath, String jsPath) async {
    final file = File(filePath);
    if (!await file.exists()) throw Exception("Source file does not exist: $filePath");

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw Exception("File is empty: $filePath");

    final base64Data = base64Encode(bytes);
    final escaped = jsonEncode(base64Data);
    final jsDir = jsPath.substring(0, jsPath.lastIndexOf('/'));

    if (jsDir.isNotEmpty) {
      await jsRT.evaluateAsync("""
        try {
          e.FS_createPath('/', '${jsDir.replaceFirst('/', '')}', true, true);
        } catch(e) {}
      """);
    }

    final result = await jsRT.evaluateAsync("""
      (function() {
        try {
          const decodedData = Base64.decode($escaped);
          g.writeFile('$jsPath', new Uint8Array(decodedData), {encoding: 'binary'});
          const stats = g.stat('$jsPath');
          return 'SUCCESS: File written, size: ' + stats.size;
        } catch (e) {
          return 'ERROR: ' + e.message;
        }
      })();
    """);

    if (result.stringResult.startsWith('ERROR:')) {
      throw Exception("JavaScript runtime error: ${result.stringResult}");
    }
  }

  Future<void> copyDirectoryToJs(String dartDirPath, String jsDirPath) async {
    final dir = Directory(dartDirPath);
    if (!await dir.exists()) return;

    await jsRT.evaluateAsync("""
      try {
        e.FS_createPath('/', '${jsDirPath.replaceFirst('/', '')}', true, true);
      } catch(e) {}
    """);

    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      final relativePath = path.relative(entity.path, from: dartDirPath);
      final targetJsPath = path.join(jsDirPath, relativePath).replaceAll(r'\', '/');

      if (entity is File) {
        await copyFileToJs(entity.path, targetJsPath);
      } else if (entity is Directory) {
        final dirRelativePath = path.relative(targetJsPath, from: '/');
        await jsRT.evaluateAsync("""
          try {
            e.FS_createPath('/', '$dirRelativePath', true, true);
          } catch(e) {}
        """);
      }
    }
  }

  Future<void> clearJsWorkDirectory(String workDir) async {
    final dirExists = eval("""
      (function() {
        try {
          return g.stat('$workDir') !== null;
        } catch(e) {
          return false;
        }
      })();
    """);

    if (dirExists.stringResult.trim().toLowerCase() == "true") {
      await jsRT.evaluateAsync("""
        (function() {
          try {
            function removeRecursive(path) {
              const entries = g.readdir(path);
              for (const entry of entries) {
                if (entry === '.' || entry === '..') continue;
                const fullPath = path + '/' + entry;
                try {
                  const stats = g.stat(fullPath);
                  if (stats.isDirectory && stats.isDirectory()) {
                    removeRecursive(fullPath);
                    g.rmdir(fullPath);
                  } else {
                    g.unlink(fullPath);
                  }
                } catch(e) {}
              }
            }
            removeRecursive('$workDir');
            g.rmdir('$workDir');
          } catch(e) {}
        })();
      """);
    }
  }

  Future<bool> compile(String inputPath) async {
    try {
      await jsRT.evaluateAsync("""
        (function() {
          try {
            sendMessageToPdfTeX({
             'command': 'run',
             'arguments': ['-interaction=nonstopmode','-output-format', 'pdf', '$inputPath']
            });
            return true;
          } catch (e) {
            return false;
          }
        })();
      """);

      await Future.delayed(Duration(milliseconds: 3000));
      return true;
    } catch (e) {
      debugPrint('❌ PDFTeX compilation failed: $e');
      return false;
    }
  }
}
