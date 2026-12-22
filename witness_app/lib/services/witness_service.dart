import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;

class WitnessService {
  /// The only place the root auditor is ever run from. `/usr/lib` is writable
  /// by root alone, so a file there cannot be planted by a local user.
  ///
  /// There is deliberately no relative or per-user fallback: a script found
  /// through the working directory would be executed as root via pkexec.
  static const installedScriptPath = '/usr/lib/witness/Witness.py';

  /// Returns the trusted script path, or null when Witness is not installed.
  String? get scriptPath {
    if (File(installedScriptPath).existsSync()) {
      return installedScriptPath;
    }
    return null;
  }

  static const _notInstalled = 'Witness is not installed at '
      '$installedScriptPath, so the root audit cannot run. '
      'Install the Witness package and try again.';

  Future<Map<String, dynamic>> checkSystem({bool saveSnapshot = false}) async {
    final script = scriptPath;
    if (script == null) {
      return {'status': 'error', 'message': _notInstalled};
    }
    try {
      final args = ['python3', script];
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

  Future<Map<String, dynamic>> isolateProcess(
    int pid, {
    bool killProcess = false,
  }) async {
    final script = scriptPath;
    if (script == null) {
      return {'status': 'error', 'message': _notInstalled};
    }
    try {
      final args = ['python3', script, '--isolate', pid.toString()];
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

  /// Adds [processKey] to the root-owned allowlist (`/etc/witness_allowlist.json`).
  ///
  /// This goes through pkexec, so the operator authenticates for every change
  /// and no unprivileged process can edit the allowlist the root auditor trusts.
  /// A key with control characters, or an empty or oversized one, is rejected here
  /// and again by the auditor.
  Future<bool> allowProcess(String processKey) async {
    final script = scriptPath;
    if (script == null || !isValidProcessKey(processKey)) return false;
    try {
      final result = await Process.run(
        'pkexec',
        ['python3', script, '--allow', processKey],
      );
      final out = result.stdout.toString();
      if (out.isEmpty) return false;
      final decoded = jsonDecode(out);
      return decoded is Map && decoded['status'] == 'success';
    } catch (_) {
      return false;
    }
  }

  /// True for a printable key of 1 to 4096 characters without control characters.
  static bool isValidProcessKey(String key) {
    if (key.isEmpty || key.length > 4096) return false;
    return !key.runes.any((rune) => rune < 32 || rune == 127);
  }

  /// Formats one CSV field safely.
  ///
  /// - A value starting with `=`, `+`, `-`, `@`, tab or carriage return is
  ///   prefixed with an apostrophe so a spreadsheet shows it as text instead of
  ///   running it as a formula.
  /// - Line breaks become spaces, so a value can never start a new row.
  /// - The field is always wrapped in double quotes, with quotes doubled
  ///   (RFC 4180), so commas and quotes cannot split or escape the field.
  static String csvField(Object? value) {
    var text = (value ?? '').toString().replaceAll(RegExp(r'[\r\n]+'), ' ');
    if (text.isNotEmpty && '=+-@\t'.contains(text[0])) {
      text = "'$text";
    }
    return '"${text.replaceAll('"', '""')}"';
  }

  /// Builds the CSV text for the scanned process map (header plus one row each).
  static String buildProcessCsv(Map<String, dynamic> allProcesses) {
    final buffer = StringBuffer()
      ..writeln(
        ['Process Key', 'Name', 'Executable', 'Command Line', 'Create Time']
            .map(csvField)
            .join(','),
      );
    allProcesses.forEach((key, value) {
      final row = value is Map ? value : const {};
      buffer.writeln(
        [key, row['name'], row['exe'], row['cmdline'], row['create_time'] ?? '0']
            .map(csvField)
            .join(','),
      );
    });
    return buffer.toString();
  }

  Future<String?> exportToCSV(Map<String, dynamic> allProcesses) async {
    try {
      final homeDir = Platform.environment['HOME'] ?? '.';
      final csvFile = File(
        p.join(homeDir, 'Downloads', 'witness_processes.csv'),
      );
      await csvFile.writeAsString(buildProcessCsv(allProcesses));
      return csvFile.path;
    } catch (error) {
      return null;
    }
  }
}
