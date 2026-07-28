import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

class WitnessService {
  String get scriptPath {
    const installedPath = '/usr/lib/witness/Witness.py';
    if (File(installedPath).existsSync()) {
      return installedPath;
    }
    const localDevPath = '/Users/charlestalk/AntiGravity/Witness/Witness.py';
    if (File(localDevPath).existsSync()) {
      return localDevPath;
    }
    return '../Witness.py'; // WARNING: Relative path depends on execution CWD
  }

  Future<Map<String, dynamic>> checkSystem({bool saveSnapshot = false}) async {
    try {
      final args = ['python3', scriptPath];
      if (saveSnapshot) args.add('--snapshot');
      
      final result = await Process.run('pkexec', args);
      
      if (result.stdout != null && result.stdout.toString().isNotEmpty) {
        return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      } else {
        return {
          'status': 'error',
          'message': 'No output from Witness backend.',
          'stderr': result.stderr.toString(),
        };
      }
    } catch (error) {
      return {
        'status': 'error',
        'message': 'Failed to execute pkexec.',
        'details': error.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> isolateProcess(int pid, {bool killProcess = false}) async {
    try {
      final args = ['python3', scriptPath, '--isolate', pid.toString()];
      if (killProcess) args.add('--kill');
      
      final result = await Process.run('pkexec', args);
      
      if (result.stdout != null && result.stdout.toString().isNotEmpty) {
        return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      } else {
        return {'status': 'error', 'message': result.stderr.toString()};
      }
    } catch (error) {
      return {'status': 'error', 'message': error.toString()};
    }
  }

  Future<bool> allowProcess(String processKey) async {
    try {
      final String homeDir = Platform.environment['HOME'] ?? '';
      if (homeDir.isEmpty) return false;
      
      final configDir = Directory(p.join(homeDir, '.config'));
      if (!await configDir.exists()) {
        await configDir.create(recursive: true);
      }
      
      final allowlistFile = File(p.join(configDir.path, 'witness_allowlist.json'));
      List<String> allowlist = [];
      
      if (await allowlistFile.exists()) {
        final contents = await allowlistFile.readAsString();
        if (contents.isNotEmpty) {
          try {
            final decoded = jsonDecode(contents) as List;
            allowlist = decoded.map((element) => element.toString()).toList();
          } catch (_) {}
        }
      }
      
      if (!allowlist.contains(processKey)) {
        allowlist.add(processKey);
        await allowlistFile.writeAsString(jsonEncode(allowlist));
      }
      
      return true; // Success! No pkexec required.
    } catch (error) {
      return false;
    }
  }

  Future<String?> exportToCSV(Map<String, dynamic> allProcesses) async {
    try {
      final String homeDir = Platform.environment['HOME'] ?? '.';
      final File csvFile = File(p.join(homeDir, 'Downloads', 'witness_processes.csv'));
      
      final StringBuffer buffer = StringBuffer();
      buffer.writeln('Process Key,Name,Executable,Command Line,Create Time');
      
      allProcesses.forEach((key, value) {
        final name = value['name']?.toString().replaceAll(',', ' ') ?? '';
        final exe = value['exe']?.toString().replaceAll(',', ' ') ?? '';
        final cmdline = value['cmdline']?.toString().replaceAll(',', ' ') ?? '';
        final createTime = value['create_time']?.toString() ?? '0';
        buffer.writeln('$key,$name,$exe,$cmdline,$createTime');
      });

      await csvFile.writeAsString(buffer.toString());
      return csvFile.path;
    } catch (error) {
      return null;
    }
  }
}
