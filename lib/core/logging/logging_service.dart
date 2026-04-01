import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class LoggingService {
  static final LoggingService _instance = LoggingService._internal();
  factory LoggingService() => _instance;
  LoggingService._internal();

  File? _logFile;

  // Added per Rule_014 to initialize persistent local logging capability.
  Future<void> init() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final path = p.join(directory.path, 'holf_app.log');
      _logFile = File(path);
      
      // Ensure file exists
      if (!await _logFile!.exists()) {
        await _logFile!.create(recursive: true);
      }
      info("LoggingService initialized");
    } catch (e) {
      print("Failed to initialize logging: $e");
    }
  }

  // Helper method to write log entries sequentially
  Future<void> _writeLog(String level, String message) async {
    if (_logFile != null) {
      final timestamp = DateTime.now().toIso8601String();
      final logEntry = "[$timestamp] [$level] $message\n";
      try {
        await _logFile!.writeAsString(logEntry, mode: FileMode.append);
      } catch (e) {
        print("Log write failed: $e");
      }
    } else {
      print("[$level] $message");
    }
  }

  void info(String message) {
    _writeLog('INFO', message);
  }

  void warn(String message) {
    _writeLog('WARN', message);
  }

  void error(String message, [dynamic error, StackTrace? stackTrace]) {
    final errMsg = error != null ? " - $error" : "";
    _writeLog('ERROR', "$message$errMsg");
    if (stackTrace != null) {
      _writeLog('TRACE', stackTrace.toString());
    }
  }
}
