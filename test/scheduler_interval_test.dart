import 'package:flutter_test/flutter_test.dart';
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
}
