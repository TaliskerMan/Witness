// Enforces the ROOT-TRUST INVARIANT documented in process_runner.dart:
// a finding's `fixCommand` is persisted to SQLite and later executed as root
// via `pkexec /bin/sh -c <fixCommand>`. Every `fixCommand` MUST therefore be a
// static, compile-time-constant string and must never interpolate scanned data.
//
// This test scans the module source files and fails the build if any
// `fixCommand` string literal contains Dart interpolation (`$`), converting a
// hand-maintained invariant into an enforced one.

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no module fixCommand interpolates non-constant (scanned) data', () {
    final modulesDir = Directory('lib/modules');
    expect(
      modulesDir.existsSync(),
      isTrue,
      reason: 'run from the package root (witness/)',
    );

    // Matches: fixCommand: '...'   or   fixCommand: "..."
    final fixCmd = RegExp(
      r'''fixCommand:\s*(['"])((?:\\.|(?!\1).)*)\1''',
      dotAll: true,
    );

    final offenders = <String>[];
    var fixCommandCount = 0;

    for (final entity in modulesDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final src = entity.readAsStringSync();
      for (final m in fixCmd.allMatches(src)) {
        fixCommandCount++;
        final literal = m.group(2)!;
        // A '$' inside a single/double-quoted Dart string literal is
        // interpolation (a literal dollar would be escaped as \$).
        if (literal.contains(r'$')) {
          offenders.add('${entity.path}\n      $literal');
        }
      }
    }

    expect(
      fixCommandCount,
      greaterThan(0),
      reason: 'expected to find fixCommand definitions to check',
    );
    expect(
      offenders,
      isEmpty,
      reason:
          'fixCommand MUST be a static constant — never interpolate scanned '
          'data (it is executed as root via pkexec). Offending fixCommands:\n'
          '${offenders.join('\n')}',
    );
  });
}
