import 'package:witness/core/db/database.dart';
import 'package:witness/core/services/scan_engine.dart';
import 'package:witness/core/services/scan_repository.dart';

/// Manages automatic background scans triggered by elapsed time.
///
/// On every app launch, [checkAndRunIfDue] is called.  It reads the
/// [_lastScanKey] setting from the DB.  If no scan has ever been run, or
/// if the elapsed time exceeds [intervalHours], a new scan is started.
///
/// The interval itself is also persisted in the DB under [_intervalKey],
/// so the Settings screen can modify it at any time.
class SchedulerService {
  /// Creates a new [SchedulerService] instance.
  SchedulerService(this._db, this._repo);
  final AppDatabase _db;
  final ScanRepository _repo;

  // ── Persisted settings keys ────────────────────────────────────────────

  static const _lastScanKey = 'scheduler_last_scan_at';
  static const _intervalKey = 'scheduler_interval_hours';
  static const _enabledKey = 'scheduler_enabled';

  // ── Public API ─────────────────────────────────────────────────────────

  /// Reads the current scheduler settings.
  Future<SchedulerSettings> getSettings() async {
    final enabled = await _readBool(_enabledKey, defaultValue: true);
    final hours = SchedulerSettings.clampInterval(
      await _readInt(_intervalKey, defaultValue: 24),
    );
    final lastStr = await _readString(_lastScanKey);
    final lastScan = lastStr != null ? DateTime.tryParse(lastStr) : null;

    return SchedulerSettings(
      enabled: enabled,
      intervalHours: hours,
      lastScanAt: lastScan,
    );
  }

  /// Persists updated scheduler settings.
  Future<void> saveSettings(SchedulerSettings settings) async {
    await _writeString(_enabledKey, settings.enabled.toString());
    await _writeString(
      _intervalKey,
      SchedulerSettings.clampInterval(settings.intervalHours).toString(),
    );
  }

  /// Called on app launch. Runs a scan if one is due.
  /// Returns true if a scan was triggered.
  Future<bool> checkAndRunIfDue() async {
    final settings = await getSettings();
    if (!settings.enabled) return false;

    final now = DateTime.now();
    final last = settings.lastScanAt;

    final isDue =
        last == null || now.difference(last).inHours >= settings.intervalHours;

    if (isDue) {
      await _runScheduledScan();
      return true;
    }
    return false;
  }

  // ── Internal ───────────────────────────────────────────────────────────

  Future<void> _runScheduledScan() async {
    final startedAt = DateTime.now();
    final engine = ScanEngine();
    final findings = await engine.runAllScans();

    await _repo.persistScan(
      findings: findings,
      triggeredBy: 'scheduled',
      startedAt: startedAt,
    );

    await _writeString(_lastScanKey, DateTime.now().toIso8601String());
  }

  // ── Settings DB helpers ────────────────────────────────────────────────

  Future<String?> _readString(String key) async {
    final row = await (_db.select(_db.settings)
          ..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<bool> _readBool(String key, {required bool defaultValue}) async {
    final value = await _readString(key);
    if (value == null) return defaultValue;
    return value == 'true';
  }

  Future<int> _readInt(String key, {required int defaultValue}) async {
    final value = await _readString(key);
    if (value == null) return defaultValue;
    return int.tryParse(value) ?? defaultValue;
  }

  Future<void> _writeString(String key, String value) async {
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now(),
          ),
        );
  }
}

// ── Value object ──────────────────────────────────────────────────────────────

/// Value object containing user configuration for the background scheduler.
class SchedulerSettings {
  /// Creates a new [SchedulerSettings] instance.
  const SchedulerSettings({
    required this.enabled,
    required this.intervalHours,
    this.lastScanAt,
  });
  final bool enabled;
  final int intervalHours;
  final DateTime? lastScanAt;

  /// Shortest and longest interval the scheduler accepts. The settings table is
  /// writable by the local user, so a stored 0 or negative value must not make a
  /// scan "due" on every launch and flood the scan history.
  static const minIntervalHours = 1;
  static const maxIntervalHours = 24 * 365;

  /// Forces [hours] into the accepted range.
  static int clampInterval(int hours) =>
      hours.clamp(minIntervalHours, maxIntervalHours).toInt();

  /// Creates a copy of this [SchedulerSettings] with the given fields replaced by the new values.
  SchedulerSettings copyWith({
    bool? enabled,
    int? intervalHours,
    DateTime? lastScanAt,
  }) =>
      SchedulerSettings(
        enabled: enabled ?? this.enabled,
        intervalHours: intervalHours ?? this.intervalHours,
        lastScanAt: lastScanAt ?? this.lastScanAt,
      );

  /// Human-readable description of the interval.
  String get intervalLabel => switch (intervalHours) {
        12 => 'Every 12 hours',
        24 => 'Daily',
        48 => 'Every 2 days',
        168 => 'Weekly',
        _ => 'Every $intervalHours hours',
      };
}
