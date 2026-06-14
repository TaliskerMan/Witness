import '../models/finding.dart';

/// Evaluator that computes the overall security rating of the scanned machine.
class RiskScorer {
  /// Calculates a 0-100 score from a list of findings, subtracting points based
  /// on finding severity (critical, high, medium, low).
  static int calculateScore(List<Finding> findings) {
    int baseScore = 100;
    
    for (var finding in findings) {
      if (finding.status != 'open') continue;
      
      switch (finding.severity) {
        case 'critical':
          baseScore -= 25;
          break;
        case 'high':
          baseScore -= 10;
          break;
        case 'medium':
          baseScore -= 5;
          break;
        case 'low':
          baseScore -= 1;
          break;
      }
    }
    
    return baseScore.clamp(0, 100);
  }
}
