import 'dart:math';
import 'package:flutter/foundation.dart';
// for usage of texlive.js
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_js/flutter_js.dart';
import 'package:path/path.dart' as path;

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
  static final PdfCompilationService _instance =
      PdfCompilationService._internal();
  factory PdfCompilationService() => _instance;
  PdfCompilationService._internal();

  // Keep track of the last compilation result
  CompilationResult? _lastCompilationResult;
  CompilationResult? get lastCompilationResult => _lastCompilationResult;

  // Get compilation result for a specific project
  CompilationResult? getResultForProject(String projectPath) {
    return _compilationResults[projectPath];
  }

  // Map to track compilation status by project path
  final Map<String, CompilationResult> _compilationResults = {};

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

    // First test if JavaScript runtime is available
    final jsRuntimeWorking = await testJavaScriptRuntime();
    if (!jsRuntimeWorking) {
      final result = CompilationResult(
        success: false,
        errorMessage:
            "PDF compilation is not available: JavaScript runtime is not working.",
        timestamp: DateTime.now(),
      );
      _lastCompilationResult = result;
      _compilationResults[projectPath] = result;
      return result;
    }

    try {
      // Initialize engine and prepare compilation
      final mainTex = path.basenameWithoutExtension(texFilePath);
      final _texEngine = WasmPDFTeX();
      debugPrint('⏳ Initializing PDF compilation engine...');
      await _texEngine.init();

      // Copy project files to JS runtime
      debugPrint('📂 Copying project files to compilation environment...');
      await _texEngine.copyDirectoryToJs(projectPath, "/");

      // Ensure the main tex file was copied correctly
      final files = await _texEngine.eval("g.readdir('/')");
      debugPrint("📄 Files in compilation environment: ${files.stringResult}");

      // Verify main tex file exists
      final mainTexExists = await _texEngine.eval(
        "g.stat('/$mainTex.tex') !== null",
      );
      if (mainTexExists.stringResult.trim().toLowerCase() != "true") {
        throw Exception(
          "Main TeX file not found in compilation environment: /$mainTex.tex",
        );
      }

      // Read tex file content for verification
      final texContent = await _texEngine.eval("g.readFile('/$mainTex.tex')");
      if (texContent.stringResult.isEmpty) {
        throw Exception("Main TeX file is empty: /$mainTex.tex");
      }

      // Run the actual compilation
      debugPrint('🔄 Compiling LaTeX document...');
      await _texEngine.compile("/$mainTex.tex");

      // Check if compilation produced a log file
      final logExists = await _texEngine.eval(
        "g.stat('/$mainTex.log') !== null",
      );
      if (logExists.stringResult.trim().toLowerCase() == "true") {
        final logContent = await _texEngine.eval("g.readFile('/$mainTex.log')");
        debugPrint(
          "📋 Compilation log snippets: ${logContent.stringResult.substring(0, min(200, logContent.stringResult.length))}...",
        );
      }

      // Check if PDF was created and fetch it
      debugPrint('📤 Retrieving compiled PDF...');
      final pdfExists = await _texEngine.eval(
        "g.stat('/$mainTex.pdf') !== null",
      );
      if (pdfExists.stringResult.trim().toLowerCase() != "true") {
        throw Exception("Compilation did not produce a PDF file");
      }

      // Read PDF data
      final pdf_base64_fut = await _texEngine.readFileBase64Async(
        "/$mainTex.pdf",
      );
      if (pdf_base64_fut == null || pdf_base64_fut.stringResult.isEmpty) {
        throw Exception("Failed to read compiled PDF data");
      }

      // Save PDF to project directory
      final pdf_base64_str = pdf_base64_fut.stringResult;
      final pdf_base64_bytes = base64Decode(pdf_base64_str);
      final pdfPath = "$projectPath/$mainTex.pdf";
      final file = File(pdfPath);
      await file.writeAsBytes(pdf_base64_bytes);

      // Return success
      final result = CompilationResult(
        success: true,
        pdfPath: pdfPath,
        timestamp: DateTime.now(),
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

  /// Test if flutter_js is working on this platform
  Future<bool> testJavaScriptRuntime() async {
    try {
      debugPrint('🧪 Testing JavaScript runtime availability...');
      final runtime = getJavascriptRuntime();
      final result = runtime.evaluate('1 + 1');
      final success = result.stringResult == '2';
      debugPrint(
        success
            ? '✅ JavaScript runtime test passed'
            : '❌ JavaScript runtime test failed: expected "2", got "${result.stringResult}"',
      );
      return success;
    } catch (e) {
      debugPrint('❌ JavaScript runtime test failed with error: $e');
      return false;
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
        await jsRT.evaluate("""
          e.FS_createPath('/','$path',true,true);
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
          await jsRT.evaluate("""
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
          print("Failed to load/write $assetPath: $e");
        }
      }
    }
  }

  Future<JsEvalResult> eval(String jsCode) async {
    return jsRT.evaluate(jsCode);
  }

  // return the base64 encoding of a file at PATH inside the
  // emcripten VM
  Future<JsEvalResult?> readFileBase64Async(String path) async {
    try {
      // First check if file exists to avoid null pointer issues
      final fileExists = await jsRT.evaluateAsync("""
        try {
          const stats = g.stat('$path');
          return stats !== null && stats !== undefined;
        } catch(e) {
          console.error('File check error:', e);
          return false;
        }
      """);

      if (fileExists.stringResult.trim().toLowerCase() != "true") {
        debugPrint("❌ File not found in JS runtime: $path");
        return null;
      }

      return await jsRT.evaluateAsync("""
        try {
          const data = g.readFile('$path');
          if (!data) throw new Error('No data read from file');
          return Base64.encode(data);
        } catch(e) {
          console.error('Read file error:', e);
          return null;
        }
      """);
    } catch (e) {
      debugPrint("❌ Error reading file $path: $e");
      return null;
    }
  }

  Future<void> writeFileString(String path, String data) async {
    final encoded = base64Encode(utf8.encode(data));
    final escaped = jsonEncode(encoded);
    jsRT.evaluateAsync("""
      try{
      g.writeFile('$path',new Uint8Array(Base64.decode($escaped)), {encoding: 'binary'});
    }
              catch(e){console.log(e);}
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

      debugPrint("🔧 Writing to JavaScript VM: $jsPath");

      final result = await jsRT.evaluateAsync("""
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
      print("❌ Dart directory does not exist: $dartDirPath");
      return;
    }

    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      final relativePath = path.relative(entity.path, from: dartDirPath);
      final targetJsPath = path
          .join(jsDirPath, relativePath)
          .replaceAll(r'\', '/');
      debugPrint(entity.path);
      if (entity is File) {
        await copyFileToJs(entity.path, targetJsPath);
      } else if (entity is Directory) {
        await jsRT.evaluateAsync("""
        try {

        e.FS_createPath('/','$relativePath',true,true);
        } catch (e) {
          console.log("mkdir error: " + e);
        }
      """);
        print("✅ Copied $dartDirPath → $targetJsPath");
      }
    }

    print("✅ Finished copying directory: $dartDirPath → $jsDirPath");
  }

  Future<void> deleteFile(String path) async {
    jsRT.evaluateAsync("""
      g.unlink('$path')
      """);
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
      """);

      // Wait a moment for completion
      await Future.delayed(Duration(milliseconds: 500));
      return true;
    } catch (e) {
      debugPrint('❌ Failed to run PDFTeX compiler: $e');
      return false;
    }
  }
}
