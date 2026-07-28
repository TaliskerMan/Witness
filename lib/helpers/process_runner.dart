import 'dart:io';

// ── Result model ──────────────────────────────────────────────────────────────

/// Model representing the output and outcome of a process execution.
class ProcessResultModel {
  /// Creates a new [ProcessResultModel] instance.
  ProcessResultModel({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });
  final int exitCode;
  final String stdout;
  final String stderr;

  bool get isSuccess => exitCode == 0;
}

// ── Runner ────────────────────────────────────────────────────────────────────

/// Safe subprocess execution helper.
///
/// ## Security contract (H-01 / H-02)
/// - [run] takes a validated argument *list*; arguments are never shell-interpolated.
/// - [runPrivileged] wraps a *static*, compile-time-fixed argument list with
///   `pkexec`. The argument list is built by callers from constant strings only;
///   user-supplied data must never appear here.
/// - Executing via `/bin/sh -c` is only permitted when the shell command string
///   is a fully static, trusted constant that contains no user input.
///
/// ## ROOT-TRUST INVARIANT (read before adding any `fixCommand`)
/// A finding's `fixCommand` is persisted to the SQLite database
/// (`~/.local/share/witness/witness.db`) and later read back and executed as
/// **root** via `pkexec /bin/sh -c <fixCommand>`. The database is therefore in
/// the root trust path.
///
/// Every `fixCommand` MUST be a **static, compile-time-constant string**. It must
/// NEVER interpolate scanned/observed data — a filename, a config value, a parsed
/// field, anything `$`-interpolated. The moment a module does
/// `fixCommand: 'rm -f $somePath'`, a poisoned/edited DB row becomes a root RCE.
/// This invariant is enforced by `test/fix_command_invariant_test.dart`, which
/// fails the build if any module's `fixCommand` literal contains interpolation.
class ProcessRunner {
  // ── Unprivileged execution ─────────────────────────────────────────────────

  /// Runs [executable] with [arguments].
  ///
  /// Arguments are passed directly to the OS without shell expansion, so
  /// no injection is possible regardless of argument content.
  static Future<ProcessResultModel> run(
    String executable,
    List<String> arguments, {
    bool runInShell = false,
  }) async {
    try {
      final result =
          await Process.run(executable, arguments, runInShell: runInShell);
      return ProcessResultModel(
        exitCode: result.exitCode,
        stdout: result.stdout.toString(),
        stderr: result.stderr.toString(),
      );
    } catch (error) {
      return ProcessResultModel(
          exitCode: -1, stdout: '', stderr: error.toString());
    }
  }

  // ── Privileged execution ───────────────────────────────────────────────────

  /// Runs [executable] with [arguments] via `pkexec` (PolicyKit elevation).
  ///
  /// **Security requirement (H-01):** [executable] and every element of
  /// [arguments] MUST be a compile-time constant or a value derived from a
  /// trusted, static source (e.g. a fixed command string from a module).
  /// Never pass user-supplied text as [executable] or any argument element.
  ///
  /// pkexec will prompt the desktop authentication agent for authorisation.
  /// The arguments are passed directly to the OS — no shell interpolation.
  static Future<ProcessResultModel> runPrivileged(
    String executable,
    List<String> arguments,
  ) async {
    try {
      // pkexec <executable> [arguments…]
      // For shell execution of static commands, executable may be /bin/sh.
      final result = await Process.run('pkexec', [executable, ...arguments]);
      return ProcessResultModel(
        exitCode: result.exitCode,
        stdout: result.stdout.toString(),
        stderr: result.stderr.toString(),
      );
    } catch (error) {
      return ProcessResultModel(
          exitCode: -1, stdout: '', stderr: error.toString());
    }
  }
}
