import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:witness/core/db/database.dart';
import 'package:witness/core/services/scan_repository.dart';
import 'package:witness/core/services/scheduler_service.dart';

void main() {
  group('SchedulerSettings.clampInterval', () {
    test('zero and negative intervals become the minimum', () {
      expect(SchedulerSettings.clampInterval(0), SchedulerSettings.minIntervalHours);
      expect(SchedulerSettings.clampInterval(-5), SchedulerSettings.minIntervalHours);
    });

    test('very large intervals become the maximum', () {
      expect(SchedulerSettings.clampInterval(1 << 40), SchedulerSettings.maxIntervalHours);
    });

    test('normal intervals are unchanged', () {
      for (final hours in [1, 12, 24, 48, 168]) {
        expect(SchedulerSettings.clampInterval(hours), hours);
      }
    });

    test('the minimum is at least one hour', () {
      expect(SchedulerSettings.minIntervalHours, greaterThanOrEqualTo(1));
    });
  });

  group('SchedulerService with a database', () {
    late AppDatabase db;
    late SchedulerService service;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      service = SchedulerService(db, ScanRepository(db));
    });
    tearDown(() => db.close());

    Future<void> storeRawInterval(String value) =>
        db.into(db.settings).insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'scheduler_interval_hours',
                value: value,
                updatedAt: DateTime.now(),
              ),
            );

    test('a zero or negative interval written straight into the database reads back as 1',
        () async {
      await storeRawInterval('0');
      expect((await service.getSettings()).intervalHours, 1);
      await storeRawInterval('-12');
      expect((await service.getSettings()).intervalHours, 1);
    });

    test('an absurdly large stored interval reads back as the maximum', () async {
      await storeRawInterval('999999999');
      expect((await service.getSettings()).intervalHours,
          SchedulerSettings.maxIntervalHours);
    });

    test('saving an out-of-range interval stores the clamped value', () async {
      await service.saveSettings(
        const SchedulerSettings(enabled: true, intervalHours: 0),
      );
      expect((await service.getSettings()).intervalHours, 1);
    });

    test('the default interval is 24 hours', () async {
      expect((await service.getSettings()).intervalHours, 24);
    });
  });
}
