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
    // simulation logic
    // // Simulate compilation delay
    // await _simulateCompilationDelay();

    // // Simulate a 90% success rate
    // final bool success = Random().nextDouble() < 0.9;

    // if (success) {
    //   // Use the existing PDF but add a timestamp parameter to force refresh
    //   // This simulates a new PDF being generated without needing multiple files
    //   final timestamp = DateTime.now().millisecondsSinceEpoch;
    //   final pdfPath = '$_basePdfPath?t=$timestamp';

    //   final result = CompilationResult(
    //     success: true,
    //     pdfPath: pdfPath,
    //     timestamp: DateTime.now(),
    //   );

    //   _lastCompilationResult = result;
    //   debugPrint('Compilation successful: ${result.pdfPath}');
    //   return result;
    // } else {
    //   // Simulate a compilation error
    //   final errorMessage = 'Fake compilation error: ${_generateRandomError()}';

    //   final result = CompilationResult(
    //     success: false,
    //     errorMessage: errorMessage,
    //     timestamp: DateTime.now(),
    //   );

    //   _lastCompilationResult = result;
    //   debugPrint('Compilation failed: ${result.errorMessage}');
    //   return result;
    // }
    // simulation logic ends
    // TODO error handling logic:
    // 1. make log and error buffer, direct stdout and stderr there
    // 2. display them somewhere in the GUI.
    final mainTex = path.basenameWithoutExtension(texFilePath);
    final _texEngine = WasmPDFTeX();
    // debugPrint(content);
    await _texEngine.init();
    await _texEngine.copyDirectoryToJs(projectPath,"/");
    // await _texEngine.writeFileString(texFilePath,content);
    final files = await _texEngine.eval("g.readdir('/')");
    debugPrint(files.stringResult);
    final files1 = await _texEngine.eval("g.readFile('/$mainTex.tex')");
    debugPrint(files1.stringResult);
    await _texEngine.compile("/$mainTex.tex");
    // final files2 = await _texEngine.eval("g.readFile('/main.log')");
    // debugPrint(files2.stringResult);
    //
    // acquire PDF and save it to the project directory
    final pdf_base64_fut = await _texEngine.readFileBase64Async("/$mainTex.pdf");
    final pdf_base64_str = pdf_base64_fut.stringResult;
    final pdf_base64_bytes = base64Decode(pdf_base64_str);
    final pdfPath = "$projectPath/$mainTex.pdf";
    final file = File(pdfPath);
    await file.writeAsBytes(pdf_base64_bytes);
    final result = CompilationResult(
      success: true,
      pdfPath: pdfPath,
      timestamp: DateTime.now(),
    );
    _lastCompilationResult = result;
    debugPrint('Compilation successful: ${result.pdfPath}');
    return result;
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


/// the PDFTeX compiler that does the comiling work
class WasmPDFTeX {
  final JavascriptRuntime jsRT = getJavascriptRuntime();
  // final StringBuffer consoleBuffer = StringBuffer();

  Future<void> init() async {
    List<String> initScripts = [
      'assets/js/base64.js',
      'assets/js/pre-pdftex.js',
      'assets/js/pdftex-worker.js',
    ];

    for (final path in initScripts) {
      final code = await rootBundle.loadString(path);
      jsRT.evaluate(code);
    }

    await preLoadFiles();
    print("all file loaded");
  }

  Future<void> preLoadFiles() async {
    String fileListString = await rootBundle.loadString("assets/texlive/texlive.lst");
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
  Future<JsEvalResult> readFileBase64Async (String path) async {
    return await jsRT.evaluateAsync("""
      Base64.encode(g.readFile('$path'));
      """);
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
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    final base64Data = base64Encode(bytes);
    final escaped = jsonEncode(base64Data); // Ensures it's safe for JS string

    await jsRT.evaluateAsync("""
      try {
        g.writeFile('$jsPath', new Uint8Array(Base64.decode($escaped)), {encoding: 'binary'});
      } catch (e) {
        console.log("Write error for $jsPath: " + e);
      }
    """);

    print("✅ Copied $filePath → $jsPath");
  } catch (e) {
    print("❌ Failed to copy $filePath → $jsPath: $e");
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
    final targetJsPath = path.join(jsDirPath, relativePath).replaceAll(r'\', '/');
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

  Future<void> compile(String inputPath) async {
    /// inputPath is the entry tex file. e.g. input.tex if it is the only one, or all references goes back to it.
    /// what you would put in the pdftex command line argument as input file
    /// do note that:
    /// 1. you should have already written that file to virtual FS in jsRT
    /// with writeFileString
    /// 2. inputPath is the path in emcc virtual FS, not in dart FS/etc.
    jsRT.evaluateAsync("""
     sendMessageToPdfTeX({
     'command': 'run',
     'arguments': ['-interaction=nonstopmode','-output-format', 'pdf', '$inputPath']
 })
      """);
  }
}
