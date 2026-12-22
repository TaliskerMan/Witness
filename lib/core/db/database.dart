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

  /// Opens the database on a caller-supplied executor (for example an in-memory one in tests).
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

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
    return openWitnessDatabase(dbFolder);
  });
}

/// Opens `witness/witness.db` under [supportDir] on a background isolate, after
/// [preparePrivateDatabaseFile] has made the file and folder private.
Future<QueryExecutor> openWitnessDatabase(Directory supportDir) async {
  final file = File(p.join(supportDir.path, 'witness', 'witness.db'));
  await preparePrivateDatabaseFile(file);
  return NativeDatabase.createInBackground(file);
}

/// Runs a command and returns its result. [Process.run] by default; tests pass a fake.
typedef CommandRunner = Future<ProcessResult> Function(
  String executable,
  List<String> arguments,
);

/// Makes sure [file] exists with mode 0600, inside a directory with mode 0700,
/// **before** SQLite opens it.
///
/// H-04: the database holds `fix_command` values that are later run as root, so
/// no other local user may read or write it, not even for a moment on first
/// launch. The directory is locked first (so the file is unreachable while it
/// is created), the empty file is created and locked next, and only then does
/// the database open it. SQLite gives its journal files the same mode as the
/// main file. A failed `chmod` throws, so the app never opens a loose file.
Future<void> preparePrivateDatabaseFile(
  File file, {
  CommandRunner run = Process.run,
}) async {
  final dir = file.parent;
  if (!dir.existsSync()) {
    await dir.create(recursive: true);
  }
  await _chmod('700', dir.path, run);
  if (!file.existsSync()) {
    await file.create();
  }
  await _chmod('600', file.path, run);
}

Future<void> _chmod(String mode, String path, CommandRunner run) async {
  final result = await run('chmod', [mode, path]);
  if (result.exitCode != 0) {
    throw FileSystemException(
      'Could not set mode $mode on the Witness data location',
      path,
    );
  }
}
