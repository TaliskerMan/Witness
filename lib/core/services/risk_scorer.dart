import '../models/finding.dart';

class RiskScorer {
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
