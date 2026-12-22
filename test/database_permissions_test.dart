import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:witness/core/db/database.dart';

int _mode(String path) => FileStat.statSync(path).mode & 0x1FF;

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('witness_db_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('a first launch creates a 0700 folder and a 0600 file before SQLite opens it',
      () async {
    final file = File(p.join(tmp.path, 'witness', 'witness.db'));
    expect(file.existsSync(), isFalse);

    await preparePrivateDatabaseFile(file);

    expect(file.existsSync(), isTrue);
    expect(_mode(file.path), 0x180); // 0600
    expect(_mode(file.parent.path), 0x1C0); // 0700
  });

  test('a loose existing file and folder are tightened', () async {
    final dir = Directory(p.join(tmp.path, 'witness'))..createSync();
    final file = File(p.join(dir.path, 'witness.db'))..writeAsStringSync('x');
    await Process.run('chmod', ['755', dir.path]);
    await Process.run('chmod', ['644', file.path]);

    await preparePrivateDatabaseFile(file);

    expect(_mode(file.path), 0x180);
    expect(_mode(dir.path), 0x1C0);
    expect(file.readAsStringSync(), 'x'); // existing data is never replaced
  });

  test('a failed chmod stops the app instead of opening a loose file', () async {
    final file = File(p.join(tmp.path, 'witness', 'witness.db'));
    Future<ProcessResult> failing(String exe, List<String> args) async =>
        ProcessResult(0, 1, '', 'Operation not permitted');

    await expectLater(
      preparePrivateDatabaseFile(file, run: failing),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('a failed chmod on the file (after the folder succeeded) also throws',
      () async {
    final file = File(p.join(tmp.path, 'witness', 'witness.db'));
    var calls = 0;
    Future<ProcessResult> secondFails(String exe, List<String> args) async {
      calls++;
      return ProcessResult(0, calls == 1 ? 0 : 1, '', '');
    }

    await expectLater(
      preparePrivateDatabaseFile(file, run: secondFails),
      throwsA(isA<FileSystemException>()),
    );
    expect(calls, 2);
  });

  test('openWitnessDatabase creates a private file and a database that works',
      () async {
    final executor = await openWitnessDatabase(tmp);
    final db = AppDatabase.forTesting(executor);
    addTearDown(db.close);

    expect(await db.select(db.scans).get(), isEmpty);

    final file = File(p.join(tmp.path, 'witness', 'witness.db'));
    expect(file.existsSync(), isTrue);
    expect(_mode(file.path), 0x180);
    expect(_mode(file.parent.path), 0x1C0);
  });
}
