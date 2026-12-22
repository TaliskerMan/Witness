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
}
