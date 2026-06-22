import 'package:flutter_test/flutter_test.dart';
import 'package:witness/core/models/finding.dart';
import 'package:witness/core/services/risk_scorer.dart';

Finding _f(String severity, {String status = 'open'}) => Finding(
      domain: 'test',
      severity: severity,
      findingKey: 'k_$severity',
      title: 't',
      description: 'd',
      whyItMatters: 'w',
      status: status,
      createdAt: DateTime(2026),
    );

void main() {
  group('RiskScorer.calculateScore', () {
    test('a clean machine scores 100', () {
      expect(RiskScorer.calculateScore([]), 100);
    });

    test('subtracts by severity', () {
      expect(RiskScorer.calculateScore([_f('critical')]), 75);
      expect(RiskScorer.calculateScore([_f('high')]), 90);
      expect(RiskScorer.calculateScore([_f('medium')]), 95);
      expect(RiskScorer.calculateScore([_f('low')]), 99);
    });

    test('only open findings count toward the deduction', () {
      expect(
        RiskScorer.calculateScore([
          _f('critical', status: 'resolved'),
          _f('critical', status: 'suppressed'),
        ]),
        100,
      );
    });

    test('the score is clamped at 0', () {
      final many = List.generate(10, (_) => _f('critical')); // -250
      expect(RiskScorer.calculateScore(many), 0);
    });
  });
}
