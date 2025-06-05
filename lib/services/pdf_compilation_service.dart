import 'dart:math';
import 'package:flutter/foundation.dart';
// for usage of texlive.js
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_js/flutter_js.dart';
import 'package:path/path.dart' as path;
import 'app_directories_service.dart';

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

/// A service that handles LaTeX to PDF compilation
/// This is a fake implementation for demonstration purposes
class PdfCompilationService {
  // Singleton pattern
  static final PdfCompilationService _instance =
      PdfCompilationService._internal();
  factory PdfCompilationService() => _instance;
  PdfCompilationService._internal();

  final AppDirectoriesService _appDirs = AppDirectoriesService();

  // Keep track of the last compilation result
  CompilationResult? _lastCompilationResult;
  CompilationResult? get lastCompilationResult => _lastCompilationResult;

  // Get compilation result for a specific project
  CompilationResult? getResultForProject(String projectPath) {
    return _compilationResults[projectPath];
  }

  // Map to track compilation status by project path
  final Map<String, CompilationResult> _compilationResults = {};
  
  // Map to track PDF file timestamps by project path
  final Map<String, DateTime> _pdfTimestamps = {};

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
    debugPrint('📝 Input content length: ${content.length} characters');
    
    // Debug: Show a preview of the input content
    final inputPreview = content.length > 200 
      ? content.substring(0, 200) + "..."
      : content;
    debugPrint("📖 Input content preview: $inputPreview");

    // Validate that project path is within app directories
    if (!await _appDirs.isPathAllowed(projectPath)) {
      final result = CompilationResult(
        success: false,
        errorMessage: "Project path is outside allowed app directories",
        timestamp: DateTime.now(),
      );
      _lastCompilationResult = result;
      _compilationResults[projectPath] = result;
      return result;
    }

    try {
      // Initialize engine and prepare compilation
      final mainTex = path.basenameWithoutExtension(texFilePath);
      final expectedPdfPath = "$projectPath/$mainTex.pdf";
      
      // Check existing PDF timestamp and size before compilation
      DateTime? previousPdfTime;
      int? previousPdfSize;
      try {
        final existingPdf = File(expectedPdfPath);
        if (await existingPdf.exists()) {
          final stat = await existingPdf.stat();
          previousPdfTime = stat.modified;
          previousPdfSize = stat.size;
          debugPrint('📅 Previous PDF timestamp: $previousPdfTime');
          debugPrint('📊 Previous PDF size: $previousPdfSize bytes');
        } else {
          debugPrint('📄 No previous PDF found');
        }
      } catch (e) {
        debugPrint('⚠️ Could not check previous PDF timestamp: $e');
      }
      
      final texEngine = WasmPDFTeX();
      debugPrint('⏳ Initializing PDF compilation engine...');
      await texEngine.init();

      // Clear any cached files from previous compilations
      debugPrint('🧹 Clearing compilation cache...');
      const jsWorkDir = "/project";
      await texEngine.clearJsWorkDirectory(jsWorkDir);
      await _clearProjectCacheFiles(projectPath, mainTex);
      
      // Clear any cached compilation results for this project
      _compilationResults.remove(projectPath);
      _pdfTimestamps.remove(projectPath);

      // Copy project files to JS runtime using relative paths
      debugPrint('📂 Copying project files to compilation environment...');
      await texEngine.copyDirectoryToJs(projectPath, jsWorkDir);

      // Update the main tex file with the latest content (this is crucial!)
      final jsTexPath = "$jsWorkDir/$mainTex.tex";
      debugPrint('📝 Updating main tex file with latest content...');
      await texEngine.writeFileString(jsTexPath, content);
      
      // Give a moment for the file to be written
      await Future.delayed(Duration(milliseconds: 100));

      // Ensure the main tex file was copied correctly
      final files = texEngine.eval("g.readdir('$jsWorkDir')");
      debugPrint("📄 Files in compilation environment: ${files.stringResult}");
      final mainTexExists = texEngine.eval("""
        (function() {
          try {
            const stats = g.stat('$jsTexPath');
            return stats !== null && stats !== undefined;
          } catch(e) {
            return false;
          }
        })();
      """);
      if (mainTexExists.stringResult.trim().toLowerCase() != "true") {
        throw Exception(
          "Main TeX file not found in compilation environment: $jsTexPath",
        );
      }

      // Read tex file content for verification and debugging
      final texContent = texEngine.eval("g.readFile('$jsTexPath')");
      if (texContent.stringResult.isEmpty) {
        throw Exception("Main TeX file is empty: $jsTexPath");
      }
      
      // Debug: Show what content is actually being compiled
      final contentPreview = texContent.stringResult.length > 200 
        ? texContent.stringResult.substring(0, 200) + "..."
        : texContent.stringResult;
      debugPrint("📖 Content being compiled: $contentPreview");
      
      // Verify the content matches what was passed in
      if (texContent.stringResult.trim() != content.trim()) {
        debugPrint("⚠️ WARNING: File content in JS environment doesn't match input content!");
        debugPrint("📄 Expected content length: ${content.length}");
        debugPrint("📄 Actual content length: ${texContent.stringResult.length}");
      } else {
        debugPrint("✅ File content successfully synchronized to JS environment");
      }

      // Run the actual compilation
      debugPrint('🔄 Compiling LaTeX document...');
      await texEngine.compile(jsTexPath);
      
      // Wait a bit longer for the PDF to be written
      debugPrint('⏳ Waiting for PDF file to be fully written...');
      await Future.delayed(Duration(milliseconds: 2000));

      // Check if compilation produced a log file
      final jsLogPath = "$jsWorkDir/$mainTex.log";
      final logExists = texEngine.eval("""
        (function() {
          try {
            const stats = g.stat('$jsLogPath');
            return stats !== null && stats !== undefined;
          } catch(e) {
            return false;
          }
        })();
      """);
      if (logExists.stringResult.trim().toLowerCase() == "true") {
        final logContent = texEngine.eval("g.readFile('$jsLogPath')");
        debugPrint(
          "📋 Compilation log snippets: ${logContent.stringResult.substring(0, min(200, logContent.stringResult.length))}...",
        );
      }

      // Check if PDF was created and fetch it
      debugPrint('📤 Retrieving compiled PDF...');
      
      // Debug: List files after compilation
      final filesAfter = texEngine.eval("g.readdir('$jsWorkDir')");
      debugPrint("📄 Files after compilation: ${filesAfter.stringResult}");
      
      // Check current working directory
      final cwd = texEngine.eval("g.cwd()");
      debugPrint("📁 Current working directory: ${cwd.stringResult}");
      
      // List files in current working directory
      final cwdFiles = texEngine.eval("g.readdir('.')");
      debugPrint("📄 Files in current directory: ${cwdFiles.stringResult}");
      
      // Search for PDF files recursively
      final findPdf = texEngine.eval("""
        (function() {
          try {
            function findFiles(dir, pattern) {
              const files = [];
              const entries = g.readdir(dir);
              for (const entry of entries) {
                if (entry === '.' || entry === '..') continue;
                const fullPath = dir + '/' + entry;
                try {
                  const stats = g.stat(fullPath);
                  if (stats.isDirectory && stats.isDirectory()) {
                    files.push(...findFiles(fullPath, pattern));
                  } else if (entry.endsWith(pattern)) {
                    files.push(fullPath);
                  }
                } catch(e) {
                  // Skip inaccessible files
                }
              }
              return files;
            }
            return JSON.stringify(findFiles('/', '.pdf'));
          } catch(e) {
            return 'ERROR: ' + e.message;
          }
        })();
      """);
      debugPrint("🔍 PDF files found: ${findPdf.stringResult}");
      
      // Try multiple possible PDF locations
      final possiblePdfPaths = [
        "$jsWorkDir/$mainTex.pdf",
        "./$mainTex.pdf", 
        "$mainTex.pdf"
      ];
      
      String? actualPdfPath;
      for (final testPath in possiblePdfPaths) {
        debugPrint("🔍 Checking for PDF at: $testPath");
        final pdfExists = texEngine.eval("""
          (function() {
            try {
              const stats = g.stat('$testPath');
              return stats !== null && stats !== undefined;
            } catch(e) {
              return false;
            }
          })();
        """);
        
        debugPrint("🔍 PDF exists at $testPath: ${pdfExists.stringResult}");
        
        if (pdfExists.stringResult.trim().toLowerCase() == "true") {
          actualPdfPath = testPath;
          break;
        }
      }
      
      if (actualPdfPath == null) {
        throw Exception("Compilation did not produce a PDF file at any expected location");
      }
      
      debugPrint("✅ Found PDF at: $actualPdfPath");

      // Read PDF data
      final pdfBase64Future = await texEngine.readFileBase64Async(actualPdfPath);
      if (pdfBase64Future == null || pdfBase64Future.stringResult.isEmpty) {
        throw Exception("Failed to read compiled PDF data");
      }

      // Save PDF to project directory
      final pdfBase64String = pdfBase64Future.stringResult;
      final pdfBase64Bytes = base64Decode(pdfBase64String);
      final pdfPath = "$projectPath/$mainTex.pdf";
      final file = File(pdfPath);
      await file.writeAsBytes(pdfBase64Bytes);
      
      // Verify the PDF was actually updated
      final newPdfStat = await file.stat();
      final newPdfTime = newPdfStat.modified;
      final newPdfSize = newPdfStat.size;
      debugPrint('📅 New PDF timestamp: $newPdfTime');
      debugPrint('📊 New PDF size: $newPdfSize bytes');
      
      bool pdfWasUpdated = true;
      if (previousPdfTime != null && previousPdfSize != null) {
        final timeIsNewer = newPdfTime.isAfter(previousPdfTime);
        final sizeChanged = newPdfSize != previousPdfSize;
        
        if (timeIsNewer || sizeChanged) {
          debugPrint('✅ PDF successfully updated');
          if (timeIsNewer) debugPrint('   ✓ Timestamp is newer');
          if (sizeChanged) debugPrint('   ✓ Size changed ($previousPdfSize → $newPdfSize bytes)');
        } else {
          debugPrint('⚠️ WARNING: PDF appears unchanged!');
          debugPrint('📊 Timestamp: $previousPdfTime → $newPdfTime');
          debugPrint('📊 Size: $previousPdfSize → $newPdfSize bytes');
          pdfWasUpdated = false;
        }
      }
      
      // Store the new PDF timestamp for future comparisons
      _pdfTimestamps[projectPath] = newPdfTime;
      
      // If PDF wasn't updated, this might indicate a compilation issue
      if (!pdfWasUpdated) {
        debugPrint('⚠️ PDF may not reflect latest changes - consider refreshing PDF viewer');
      }

      // Return success
      final result = CompilationResult(
        success: true,
        pdfPath: pdfPath,
        timestamp: DateTime.now(),
        pdfWasUpdated: pdfWasUpdated,
      );
      _lastCompilationResult = result;
      _compilationResults[projectPath] = result;
      debugPrint('✅ Compilation successful: ${result.pdfPath}');
      return result;
    } catch (e) {
      debugPrint('❌ Compilation failed: $e');
      final result = CompilationResult(
        success: false,
        errorMessage: "Compilation error: $e",
        timestamp: DateTime.now(),
      );
      _lastCompilationResult = result;
      _compilationResults[projectPath] = result;
      return result;
    }
  }

  /// Clear the last compilation result
  void clearLastResult() {
    _lastCompilationResult = null;
  }
  
  /// Get the PDF timestamp for a project (useful for checking if PDF viewer needs refresh)
  DateTime? getPdfTimestamp(String projectPath) {
    return _pdfTimestamps[projectPath];
  }
  
  /// Clear PDF timestamp for a project (useful when project is deleted)
  void clearPdfTimestamp(String projectPath) {
    _pdfTimestamps.remove(projectPath);
  }
  
  /// Clear cached compilation files from project directory
  Future<void> _clearProjectCacheFiles(String projectPath, String mainTexName) async {
    try {
      final cacheFiles = [
        '$projectPath/$mainTexName.aux',
        '$projectPath/$mainTexName.log',
        '$projectPath/$mainTexName.fls',
        '$projectPath/$mainTexName.fdb_latexmk',
        '$projectPath/$mainTexName.synctex.gz',
        '$projectPath/$mainTexName.out',
        '$projectPath/$mainTexName.toc',
        '$projectPath/$mainTexName.bbl',
        '$projectPath/$mainTexName.blg',
        '$projectPath/$mainTexName.idx',
        '$projectPath/$mainTexName.ind',
        '$projectPath/$mainTexName.ilg',
        '$projectPath/$mainTexName.nav',
        '$projectPath/$mainTexName.snm',
        '$projectPath/$mainTexName.vrb',
        // Also clear the old PDF to ensure fresh compilation
        '$projectPath/$mainTexName.pdf',
      ];
      
      for (final filePath in cacheFiles) {
        final file = File(filePath);
        if (await file.exists()) {
          await file.delete();
          debugPrint('🗑️ Deleted cache file: ${path.basename(filePath)}');
        }
      }
      debugPrint('✅ Project cache cleared');
    } catch (e) {
      debugPrint('⚠️ Error clearing project cache: $e');
    }
  }
}

/// the PDFTeX compiler that does the comiling work
class WasmPDFTeX {
  JavascriptRuntime? _jsRT;
  // final StringBuffer consoleBuffer = StringBuffer();

  /// Get the JavaScript runtime, ensuring it's initialized
  JavascriptRuntime get jsRT {
    if (_jsRT == null) {
      throw StateError('WasmPDFTeX not initialized. Call init() first.');
    }
    return _jsRT!;
  }

  Future<void> init() async {
    // Check if flutter_js is available on this platform
    if (!_isFlutterJsSupported()) {
      throw Exception(
        'PDF compilation is not supported on this platform. '
        'The flutter_js plugin is not available or not properly configured.',
      );
    }

    // Initialize the JavaScript runtime safely with retries
    const maxRetries = 5;
    const baseDelay = Duration(milliseconds: 1000);

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        debugPrint(
          '🔧 Initializing JavaScript runtime for PDF compilation (attempt $attempt/$maxRetries)...',
        );

        // Progressive delay - longer wait for each retry
        await Future.delayed(
          Duration(milliseconds: baseDelay.inMilliseconds * attempt),
        );

        // Try to get the JavaScript runtime
        late final JavascriptRuntime runtime;
        try {
          runtime = getJavascriptRuntime();
        } catch (e) {
          throw Exception('getJavascriptRuntime() failed: $e');
        }

        // Verify the runtime is actually working by doing a simple test
        final testResult = runtime.evaluate('1 + 1');
        if (testResult.stringResult != '2') {
          throw Exception(
            'JavaScript runtime test failed: expected "2", got "${testResult.stringResult}"',
          );
        }

        _jsRT = runtime;
        debugPrint(
          '✅ JavaScript runtime initialized successfully on attempt $attempt',
        );
        break;
      } catch (e) {
        debugPrint(
          '❌ Failed to initialize JavaScript runtime on attempt $attempt: $e',
        );

        if (attempt == maxRetries) {
          // Last attempt failed, provide detailed error information
          throw Exception(
            'Failed to initialize PDF compilation engine after $maxRetries attempts. '
            'Original error: ${e.toString()}',
          );
        }

        // Wait before next retry
        if (attempt < maxRetries) {
          await Future.delayed(Duration(milliseconds: 500 * attempt));
        }
      }
    }

    // Load JavaScript libraries
    List<String> initScripts = [
      'assets/js/base64.js',
      'assets/js/pre-pdftex.js',
      'assets/js/pdftex-worker.js',
    ];

    for (final path in initScripts) {
      try {
        final code = await rootBundle.loadString(path);
        jsRT.evaluate(code);
        debugPrint('✅ Loaded JavaScript library: $path');
      } catch (e) {
        throw Exception('Failed to load JavaScript library $path: $e');
      }
    }

    await preLoadFiles();
    debugPrint("✅ All files loaded successfully");
  }

  /// Check if flutter_js is supported on this platform
  bool _isFlutterJsSupported() {
    try {
      // Check platform compatibility
      if (kIsWeb) {
        debugPrint('⚠️ flutter_js on Web platform may have limitations');
        return true; // flutter_js supports web but with limitations
      }

      if (Platform.isMacOS) {
        debugPrint('✅ flutter_js supports macOS');
        return true;
      } else if (Platform.isIOS) {
        debugPrint('✅ flutter_js supports iOS');
        return true;
      } else if (Platform.isAndroid) {
        debugPrint('✅ flutter_js supports Android');
        return true;
      } else if (Platform.isWindows) {
        debugPrint('✅ flutter_js supports Windows');
        return true;
      } else if (Platform.isLinux) {
        debugPrint('✅ flutter_js supports Linux');
        return true;
      } else {
        debugPrint(
          '❌ flutter_js may not support this platform: ${Platform.operatingSystem}',
        );
        return false;
      }
    } catch (e) {
      debugPrint('❌ flutter_js platform check failed: $e');
      return false;
    }
  }

  Future<void> preLoadFiles() async {
    String fileListString = await rootBundle.loadString(
      "assets/texlive/texlive.lst",
    );
    final lines = fileListString.split("\n");

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      int lastSlash = line.lastIndexOf('/');
      if (lastSlash < 0) continue;

      String filename = line.substring(lastSlash + 1);
      String path = line.substring(0, lastSlash);

      if (filename == '.') {
        jsRT.evaluate("""
          try {
            e.FS_createPath('/','$path',true,true);
          } catch (e) {
            console.error('createPath failed for $path:', e);
          }
        """);
      } else {
        String assetPath = 'assets/texlive$path/$filename';
        try {
          ByteData data = await rootBundle.load(assetPath);
          Uint8List bytes = data.buffer.asUint8List();
          String base64String = base64Encode(bytes);
          String escapedBase64 = jsonEncode(
            base64String,
          ); // auto-quotes & escapes
          // added \"\" at both end

          // print(base64String);
          // print(escapedBase64);
          jsRT.evaluate("""
            try {
              e.FS_createPath('/','$path',true,true);
            } catch (e) {
              console.error('createPath on $path failed:', e);
            }
            try{
            g.writeFile('$path/$filename', new Uint8Array(Base64.decode($escapedBase64)), {encoding: 'binary'});
            }
              catch(e){console.log(e);}
          """);
          // return;
        } catch (e) {
          debugPrint("Failed to load/write $assetPath: $e");
        }
      }
    }
  }

  JsEvalResult eval(String jsCode) {
    return jsRT.evaluate(jsCode);
  }

  // return the base64 encoding of a file at PATH inside the
  // emcripten VM
  Future<JsEvalResult?> readFileBase64Async(String path) async {
    try {
      // First check if file exists to avoid null pointer issues
      final fileExists = await jsRT.evaluateAsync("""
        (function() {
          try {
            const stats = g.stat('$path');
            return stats !== null && stats !== undefined;
          } catch(e) {
            console.error('File check error:', e);
            return false;
          }
        })();
      """);

      if (fileExists.stringResult.trim().toLowerCase() != "true") {
        debugPrint("❌ File not found in JS runtime: $path");
        return null;
      }

      return await jsRT.evaluateAsync("""
        (function() {
          try {
            const data = g.readFile('$path');
            if (!data) throw new Error('No data read from file');
            return Base64.encode(data);
          } catch(e) {
            console.error('Read file error:', e);
            return null;
          }
        })();
      """);
    } catch (e) {
      debugPrint("❌ Error reading file $path: $e");
      return null;
    }
  }

  Future<void> writeFileString(String path, String data) async {
    final encoded = base64Encode(utf8.encode(data));
    final escaped = jsonEncode(encoded);

    // Ensure parent directory exists
    final dir = path.substring(0, path.lastIndexOf('/'));
    if (dir.isNotEmpty) {
      await jsRT.evaluateAsync("""
        try {
          e.FS_createPath('/', '${dir.replaceFirst('/', '')}', true, true);
        } catch (e) {
          console.log("mkdir error for $dir: " + e);
        }
      """);
    }

    await jsRT.evaluateAsync("""
      try{
        g.writeFile('$path',new Uint8Array(Base64.decode($escaped)), {encoding: 'binary'});
      } catch(e){
        console.log('writeFileString error:', e);
      }
    """);
  }

  Future<void> copyFileToJs(String filePath, String jsPath) async {
    try {
      debugPrint("📁 Attempting to copy: $filePath → $jsPath");

      final file = File(filePath);

      // Check if file exists and is readable
      if (!await file.exists()) {
        throw Exception("Source file does not exist: $filePath");
      }

      final stat = await file.stat();
      debugPrint(
        "📊 File stats - Size: ${stat.size} bytes, Type: ${stat.type}",
      );

      final bytes = await file.readAsBytes();
      debugPrint("📦 Read ${bytes.length} bytes from $filePath");

      if (bytes.isEmpty) {
        throw Exception("File is empty: $filePath");
      }

      final base64Data = base64Encode(bytes);
      final escaped = jsonEncode(base64Data); // Ensures it's safe for JS string

      // Ensure parent directory exists in JS runtime
      final jsDir = jsPath.substring(0, jsPath.lastIndexOf('/'));
      if (jsDir.isNotEmpty) {
        await jsRT.evaluateAsync("""
          try {
            e.FS_createPath('/', '${jsDir.replaceFirst('/', '')}', true, true);
          } catch (e) {
            console.log("mkdir error for $jsDir: " + e);
          }
        """);
      }

      debugPrint("🔧 Writing to JavaScript VM: $jsPath");

      final result = await jsRT.evaluateAsync("""
      (function() {
        try {
          if (typeof g === 'undefined') {
            throw new Error('g (filesystem object) is undefined');
          }
          if (typeof Base64 === 'undefined') {
            throw new Error('Base64 decoder is undefined');
          }
          
          const decodedData = Base64.decode($escaped);
          g.writeFile('$jsPath', new Uint8Array(decodedData), {encoding: 'binary'});
          
          // Verify the file was written
          const stats = g.stat('$jsPath');
          return 'SUCCESS: File written, size: ' + stats.size;
        } catch (e) {
          return 'ERROR: ' + e.message;
        }
      })();
    """);

      debugPrint("🔍 JS Runtime result: ${result.stringResult}");

      if (result.stringResult.startsWith('ERROR:')) {
        throw Exception("JavaScript runtime error: ${result.stringResult}");
      }

      debugPrint("✅ Successfully copied $filePath → $jsPath");
    } catch (e) {
      debugPrint("❌ Failed to copy $filePath → $jsPath: $e");
      rethrow; // Re-throw to propagate the error up
    }
  }

  /// Recursively copy a Dart directory (and all subdirs) into JS VM
  Future<void> copyDirectoryToJs(String dartDirPath, String jsDirPath) async {
    final dir = Directory(dartDirPath);
    if (!await dir.exists()) {
      debugPrint("❌ Dart directory does not exist: $dartDirPath");
      return;
    }

    // Ensure the target directory exists in JS runtime
    await jsRT.evaluateAsync("""
      try {
        e.FS_createPath('/', '${jsDirPath.replaceFirst('/', '')}', true, true);
      } catch (e) {
        console.log("mkdir error for base path: " + e);
      }
    """);

    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      final relativePath = path.relative(entity.path, from: dartDirPath);
      final targetJsPath = path
          .join(jsDirPath, relativePath)
          .replaceAll(r'\', '/');

      if (entity is File) {
        await copyFileToJs(entity.path, targetJsPath);
      } else if (entity is Directory) {
        // Create directory path relative to root in JS runtime
        final dirRelativePath = path.relative(targetJsPath, from: '/');
        await jsRT.evaluateAsync("""
          try {
            e.FS_createPath('/', '$dirRelativePath', true, true);
          } catch (e) {
            console.log("mkdir error for $dirRelativePath: " + e);
          }
        """);
        debugPrint("✅ Created directory: $targetJsPath");
      }
    }

    debugPrint("✅ Finished copying directory: $dartDirPath → $jsDirPath");
  }

  Future<void> deleteFile(String path) async {
    jsRT.evaluateAsync("""
      g.unlink('$path')
      """);
  }
  
  /// Clear the JavaScript work directory completely
  Future<void> clearJsWorkDirectory(String workDir) async {
    try {
      debugPrint('🧹 Clearing JavaScript work directory: $workDir');
      
      // First check if directory exists
      final dirExists = eval("""
        (function() {
          try {
            const stats = g.stat('$workDir');
            return stats !== null && stats !== undefined;
          } catch(e) {
            return false;
          }
        })();
      """);
      
      if (dirExists.stringResult.trim().toLowerCase() == "true") {
        // Remove the entire directory recursively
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
                  } catch(e) {
                    console.log('Error removing: ' + fullPath + ' - ' + e);
                  }
                }
              }
              removeRecursive('$workDir');
              g.rmdir('$workDir');
              return 'SUCCESS';
            } catch(e) {
              return 'ERROR: ' + e.message;
            }
          })();
        """);
        
        debugPrint('✅ JavaScript work directory cleared');
      } else {
        debugPrint('📁 JavaScript work directory does not exist, skipping clear');
      }
    } catch (e) {
      debugPrint('⚠️ Error clearing JavaScript work directory: $e');
    }
  }

  Future<bool> compile(String inputPath) async {
    /// inputPath is the entry tex file. e.g. input.tex if it is the only one, or all references goes back to it.
    /// what you would put in the pdftex command line argument as input file
    /// do note that:
    /// 1. you should have already written that file to virtual FS in jsRT
    /// with writeFileString
    /// 2. inputPath is the path in emcc virtual FS, not in dart FS/etc.
    try {
      debugPrint('⚙️ Running PDFTeX compiler on $inputPath');
      await jsRT.evaluateAsync("""
        (function() {
          try {
            sendMessageToPdfTeX({
             'command': 'run',
             'arguments': ['-interaction=nonstopmode','-output-format', 'pdf', '$inputPath']
            });
            return true;
          } catch (e) {
            console.error('PDFTeX error:', e);
            return false;
          }
        })();
      """);

      // Wait longer for compilation to complete - PDFTeX is slower than expected
      debugPrint('⏳ Waiting for PDFTeX compilation to complete...');
      await Future.delayed(Duration(milliseconds: 3000));
      return true;
    } catch (e) {
      debugPrint('❌ Failed to run PDFTeX compiler: $e');
      return false;
    }
  }
}
