import 'package:witness/core/models/finding.dart';

/// Evaluator that computes the overall security rating of the scanned machine.
class RiskScorer {
  /// Calculates a 0-100 score from a list of findings, subtracting points based
  /// on finding severity (critical, high, medium, low).
  static int calculateScore(List<Finding> findings) {
    var baseScore = 100;

    for (final finding in findings) {
      if (finding.status != 'open') continue;

      switch (finding.severity) {
        case 'critical':
          baseScore -= 25;
        case 'high':
          baseScore -= 10;
        case 'medium':
          baseScore -= 5;
        case 'low':
          baseScore -= 1;
      }
    }

    return baseScore.clamp(0, 100);
  }
}
