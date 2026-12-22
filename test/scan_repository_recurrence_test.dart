import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witness/core/db/database.dart';
import 'package:witness/core/models/finding.dart';
import 'package:witness/core/services/scan_repository.dart';

Finding _finding() => Finding(
      domain: 'ssh',
      severity: 'high',
      findingKey: 'ssh.root_login',
      title: 'Root login enabled',
      description: 'd',
      whyItMatters: 'w',
      createdAt: DateTime(2026, 12, 22),
    );

void main() {
  late AppDatabase db;
  late ScanRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ScanRepository(db);
  });
  tearDown(() => db.close());

  Future<FindingRecord> persistAndGet() async {
    final scanId = await repo.persistScan(
      findings: [_finding()],
      triggeredBy: 'manual',
      startedAt: DateTime.now(),
    );
    return (await repo.findingsForScan(scanId)).single;
  }

  test('a new finding starts as open', () async {
    expect((await persistAndGet()).status, 'open');
  });

  test('a resolved finding that comes back is shown as recurred', () async {
    final first = await persistAndGet();
    await repo.updateFindingStatus(
      findingId: first.id,
      newStatus: 'resolved',
      actionTaken: 'User resolved finding',
    );
    expect((await persistAndGet()).status, 'recurred');
  });

  test('a suppressed finding that comes back is still shown as recurred',
      () async {
    final first = await persistAndGet();
    await repo.updateFindingStatus(
      findingId: first.id,
      newStatus: 'suppressed',
      actionTaken: 'User suppressed finding',
    );
    expect((await persistAndGet()).status, 'recurred');
  });

  test('a finding that was never closed stays open on the next scan', () async {
    await persistAndGet();
    expect((await persistAndGet()).status, 'open');
  });
}
