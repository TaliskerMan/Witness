import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

@DataClassName('ScanRecord')

/// Represents a record of a system scan execution.
class Scans extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  IntColumn get score => integer().nullable()();
  TextColumn get hostname => text()();
  TextColumn get osVersion => text().nullable()();
  TextColumn get kernel => text().nullable()();
  TextColumn get triggeredBy => text()(); // 'manual' | 'scheduled'
}

@DataClassName('FindingRecord')

/// Represents a security vulnerability or misconfiguration found during a scan.
class Findings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get scanId => integer().references(Scans, #id)();
  TextColumn get domain => text()();
  TextColumn get severity => text()(); // critical|high|medium|low|info
  TextColumn get findingKey => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get whyItMatters => text().nullable()();
  TextColumn get rawEvidence => text().nullable()();
  TextColumn get fixCommand => text().nullable()();
  TextColumn get fixNotes => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('RemediationLogRecord')

/// Records the details and results of guided remediation actions taken on a finding.
class RemediationLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get findingId => integer().references(Findings, #id)();
  TextColumn get actionTaken => text()();
  TextColumn get stdout => text().nullable()();
  TextColumn get stderr => text().nullable()();
  IntColumn get exitCode => integer().nullable()();
  DateTimeColumn get appliedAt => dateTime()();
  TextColumn get appliedBy => text()();
}

@DataClassName('SnapshotRecord')

/// Stores raw state metadata for specific domains for auditing/historical comparisons.
class Snapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get scanId => integer().references(Scans, #id)();
  TextColumn get domain => text()();
  TextColumn get dataJson => text()();
  DateTimeColumn get takenAt => dateTime()();
}

@DataClassName('SettingRecord')

/// Stores application configuration parameters as key-value pairs.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Scans, Findings, RemediationLog, Snapshots, Settings])

/// Drift-backed database manager exposing entities and handling local SQLite persistence.
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;
}

/// Establishes a connection to the SQLite database.
///
/// Ensures the database is stored in a secure location and applies
/// correct POSIX permissions (0600) on the file level.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationSupportDirectory();
    final file = File(p.join(dbFolder.path, 'witness', 'witness.db'));

    // H-04: Enforce 0600 on the database file so only the owning user can
    // read or write it.  We set this before AND after creation so the
    // permission is correct from the first byte written.
    if (file.existsSync()) {
      await Process.run('chmod', ['600', file.path]);
    }

    final db = NativeDatabase.createInBackground(file);

    // Set permission again after creation in case the file was just created.
    await Process.run('chmod', ['600', file.path]);

    return db;
  });
}
