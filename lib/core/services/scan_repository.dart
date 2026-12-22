import 'dart:io';

import 'package:drift/drift.dart';
import 'package:witness/core/db/database.dart';
import 'package:witness/core/models/finding.dart';
import 'package:witness/core/services/risk_scorer.dart';
import 'package:witness/core/services/scan_engine.dart' show ScanEngine;

/// All database interaction for scans and findings is funnelled through
/// this class.  [ScanEngine] and UI widgets must never touch [AppDatabase]
/// directly.
/// Repository routing all database transactions for system scans and findings.
///
/// Ensures scan results and history are correctly persisted and retrieved.
class ScanRepository {
  /// Creates a new [ScanRepository] with the given [AppDatabase].
  ScanRepository(this._db);
  final AppDatabase _db;

  // ── System info helpers ────────────────────────────────────────────────

  Future<String> _hostname() async {
    try {
      final r = await Process.run('hostname', []);
      return (r.stdout as String).trim();
    } catch (_) {
      return 'unknown';
    }
  }

  Future<String?> _osVersion() async {
    try {
      final r = await Process.run('lsb_release', ['-ds']);
      final out = (r.stdout as String).trim();
      return out.isNotEmpty ? out : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _kernel() async {
    try {
      final r = await Process.run('uname', ['-r']);
      final out = (r.stdout as String).trim();
      return out.isNotEmpty ? out : null;
    } catch (_) {
      return null;
    }
  }

  // ── Core scan persistence ──────────────────────────────────────────────

  /// Persists a completed scan with all of its [findings].
  ///
  /// Logic for previously-closed findings that recur:
  ///   - If a finding with the same [findingKey] was `suppressed` or
  ///     `resolved` in its most recent earlier record, this scan creates a
  ///     **new** record for it.  The old record stays as history.  The new
  ///     record gets status `recurred` so the UI shows a regression badge and
  ///     the remediation history is not lost.
  Future<int> persistScan({
    required List<Finding> findings,
    required String triggeredBy,
    required DateTime startedAt,
  }) async {
    final hostname = await _hostname();
    final osVersion = await _osVersion();
    final kernel = await _kernel();
    final finishedAt = DateTime.now();
    final score = RiskScorer.calculateScore(findings);

    // Insert the scan record
    final scanId = await _db.into(_db.scans).insert(
          ScansCompanion.insert(
            startedAt: startedAt,
            finishedAt: Value(finishedAt),
            score: Value(score),
            hostname: hostname,
            osVersion: Value(osVersion),
            kernel: Value(kernel),
            triggeredBy: triggeredBy,
          ),
        );

    // Fetch every finding key whose latest record is closed (suppressed or resolved)
    final closedKeys = await _closedKeysForHost(hostname);

    // Insert findings
    for (final f in findings) {
      // A suppressed or resolved finding that reappears → status = 'recurred'
      final effectiveStatus =
          closedKeys.contains(f.findingKey) ? 'recurred' : 'open';

      await _db.into(_db.findings).insert(
            FindingsCompanion.insert(
              scanId: scanId,
              domain: f.domain,
              severity: f.severity,
              findingKey: f.findingKey,
              title: f.title,
              description: f.description,
              whyItMatters: Value(f.whyItMatters),
              rawEvidence: Value(f.rawEvidence),
              fixCommand: Value(f.fixCommand),
              fixNotes: Value(f.fixNotes),
              status: Value(effectiveStatus),
              createdAt: finishedAt,
            ),
          );
    }

    return scanId;
  }

  /// Statuses that mean "the user has closed this finding". A finding that is
  /// detected again after one of these is a recurrence, not a new finding.
  static const closedStatuses = ['suppressed', 'resolved'];

  /// Returns all [findingKey]s whose most-recent record (for any scan) is
  /// `suppressed` or `resolved` — used to detect recurrences.
  ///
  /// **Security note (H-03):** This is the only raw SQL in the repository.
  /// The query text is a compile-time constant — no user-supplied data is
  /// interpolated into the SQL string.  The single parameter ([hostname]) is
  /// bound via Drift's [Variable] API which uses a proper prepared-statement
  /// placeholder, making SQL injection impossible.
  Future<Set<String>> _closedKeysForHost(String hostname) async {
    // Get the most-recent status per findingKey via a raw join
    final query = _db.customSelect(
      '''
      SELECT f.finding_key
      FROM findings f
      INNER JOIN scans s ON f.scan_id = s.id
      WHERE s.hostname = ?
        AND f.status IN ('suppressed', 'resolved')
        AND f.id = (
          SELECT MAX(f2.id)
          FROM findings f2
          INNER JOIN scans s2 ON f2.scan_id = s2.id
          WHERE f2.finding_key = f.finding_key AND s2.hostname = s.hostname
        )
      ''',
      variables: [Variable.withString(hostname)],
      readsFrom: {_db.findings, _db.scans},
    );

    final rows = await query.get();
    return rows.map((r) => r.read<String>('finding_key')).toSet();
  }

  // ── History reads ──────────────────────────────────────────────────────

  /// Returns the [n] most-recent scan records (newest first).
  Future<List<ScanRecord>> recentScans({int limit = 20}) async {
    return (_db.select(_db.scans)
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(limit))
        .get();
  }

  /// Returns all [FindingRecord]s for a given [scanId].
  Future<List<FindingRecord>> findingsForScan(int scanId) async {
    return (_db.select(_db.findings)..where((f) => f.scanId.equals(scanId)))
        .get();
  }

  /// Returns the single most-recent scan, or null if no scans exist.
  Future<ScanRecord?> latestScan() async {
    return (_db.select(_db.scans)
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Returns findings for the latest scan that the dashboard should display.
  Future<List<FindingRecord>> latestFindings() async {
    final scan = await latestScan();
    if (scan == null) return [];
    return findingsForScan(scan.id);
  }

  /// Scores from the last [n] scans, newest-last (for trend charts).
  Future<List<int>> scoreTrend({int limit = 7}) async {
    final scans = await recentScans(limit: limit);
    // Reverse so the sparkline reads oldest→newest
    return scans.reversed
        .where((s) => s.score != null)
        .map((s) => s.score!)
        .toList();
  }

  // ── Finding lifecycle ──────────────────────────────────────────────────

  /// Marks a finding as [newStatus] and records an entry in [RemediationLog].
  Future<void> updateFindingStatus({
    required int findingId,
    required String newStatus,
    required String actionTaken,
    String? reason,
  }) async {
    await (_db.update(_db.findings)..where((f) => f.id.equals(findingId)))
        .write(FindingsCompanion(status: Value(newStatus)));

    await _db.into(_db.remediationLog).insert(
          RemediationLogCompanion.insert(
            findingId: findingId,
            actionTaken: actionTaken,
            stdout: Value(reason),
            appliedAt: DateTime.now(),
            appliedBy: 'user',
          ),
        );
  }

  /// Logs the outcome of an executed fix command.
  Future<void> logRemediation({
    required int findingId,
    required String actionTaken,
    String? stdout,
    String? stderr,
    int? exitCode,
  }) async {
    await _db.into(_db.remediationLog).insert(
          RemediationLogCompanion.insert(
            findingId: findingId,
            actionTaken: actionTaken,
            stdout: Value(stdout),
            stderr: Value(stderr),
            exitCode: Value(exitCode),
            appliedAt: DateTime.now(),
            appliedBy: 'user',
          ),
        );
  }

  /// Returns the most recent [FindingRecord] for a given [findingKey] across
  /// all scans, or null if it has never been seen.
  Future<FindingRecord?> latestRecordForKey(String findingKey) async {
    return (_db.select(_db.findings)
          ..where((f) => f.findingKey.equals(findingKey))
          ..orderBy([(f) => OrderingTerm.desc(f.id)])
          ..limit(1))
        .getSingleOrNull();
  }
}
