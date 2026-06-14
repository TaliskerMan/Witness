import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/database.dart';
import '../../core/models/finding.dart';
import '../../core/services/scan_engine.dart';
import '../../core/services/providers.dart';
import '../../core/services/risk_scorer.dart';

// ── Providers ─────────────────────────────────────────────────────────────────


/// Reads the latest persisted findings from the DB on cold start.
final _latestFindingsRecordsProvider =
    FutureProvider<List<FindingRecord>>((ref) async {
  return ref.watch(scanRepositoryProvider).latestFindings();
});

/// Score trend (for sparkline) — last 7 scans.
final _scoreTrendProvider = FutureProvider<List<int>>((ref) async {
  return ref.watch(scanRepositoryProvider).scoreTrend(limit: 7);
});

// ── Widget ────────────────────────────────────────────────────────────────────

/// Stateful consumer widget rendering the main dashboard GUI of Witness.
///
/// Displays the overall security health score, score sparkline, and listing
/// of active security findings with details.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _isScanning = false;
  List<Finding> _findings = [];
  int _score = 100;
  bool _hasRunOnce = false;

  @override
  void initState() {
    super.initState();
    // Load persisted findings on first open, then auto-scan
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  Future<void> _initLoad() async {
    // 1. Show persisted data immediately so the UI isn't blank.
    final repo = ref.read(scanRepositoryProvider);
    final persisted = await repo.latestFindings();
    if (persisted.isNotEmpty && mounted) {
      setState(() {
        _score = persisted
            .where((f) => f.status == 'open' || f.status == 'recurred')
            .fold(100, (score, f) {
          switch (f.severity) {
            case 'critical':
              return score - 25;
            case 'high':
              return score - 10;
            case 'medium':
              return score - 5;
            case 'low':
              return score - 1;
            default:
              return score;
          }
        }).clamp(0, 100);
      });
    }

    // 2. Ask the scheduler whether a new scan is due.
    //    This runs a scan automatically only if the interval has elapsed,
    //    otherwise we simply display the already-loaded persisted results.
    if (!_hasRunOnce) {
      _hasRunOnce = true;
      final scheduler = ref.read(schedulerServiceProvider);
      final triggered = await scheduler.checkAndRunIfDue();
      if (triggered) {
        // Scheduler ran a scan in the background — refresh UI state from DB.
        ref.invalidate(_latestFindingsRecordsProvider);
        ref.invalidate(_scoreTrendProvider);
        final refreshed = await repo.latestFindings();
        if (mounted) {
          setState(() {
            _score = refreshed
                .where((f) => f.status == 'open' || f.status == 'recurred')
                .fold(100, (score, f) {
              switch (f.severity) {
                case 'critical':
                  return score - 25;
                case 'high':
                  return score - 10;
                case 'medium':
                  return score - 5;
                case 'low':
                  return score - 1;
                default:
                  return score;
              }
            }).clamp(0, 100);
          });
        }
      }
    }
  }

  Future<void> _runScan() async {
    if (!mounted) return;
    setState(() {
      _isScanning = true;
    });

    final startedAt = DateTime.now();
    final engine = ScanEngine();
    final results = await engine.runAllScans();

    // Persist to database
    final repo = ref.read(scanRepositoryProvider);
    await repo.persistScan(
      findings: results,
      triggeredBy: 'manual',
      startedAt: startedAt,
    );

    // Refresh dependent providers
    ref.invalidate(_latestFindingsRecordsProvider);
    ref.invalidate(_scoreTrendProvider);

    if (mounted) {
      setState(() {
        _findings = results;
        _score = RiskScorer.calculateScore(results);
        _isScanning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final trendAsync = ref.watch(_scoreTrendProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Witness'),
            const SizedBox(width: 8),
            Image.asset(
              'assets/witness.png',
              height: 28,
              width: 28,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'Scan History',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Rescan Now',
            onPressed: _isScanning ? null : _runScan,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About',
            onPressed: () => context.push('/about'),
          ),
        ],
      ),
      body: _isScanning && _findings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildScoreHeader(context, trendAsync),
                Expanded(child: _buildFindingsList(context)),
              ],
            ),
    );
  }

  // ── Score header ───────────────────────────────────────────────────────

  Widget _buildScoreHeader(BuildContext context, AsyncValue<List<int>> trend) {
    Color scoreColor = const Color(0xFF4CAF50);
    if (_score < 80) scoreColor = Colors.orange;
    if (_score < 50) scoreColor = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        children: [
          Text('System Health Score',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  )),
          const SizedBox(height: 8),
          Text(
            '$_score',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: scoreColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          _ScoreBand(score: _score),
          const SizedBox(height: 12),
          trend.when(
            data: (scores) => scores.length >= 2
                ? _ScoreTrendSparkline(scores: scores, color: scoreColor)
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          if (_isScanning) ...[
            const SizedBox(height: 12),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 8),
                Text('Scanning…'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Findings list ──────────────────────────────────────────────────────

  Widget _buildFindingsList(BuildContext context) {
    if (_findings.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_user,
                size: 64,
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            const Text('No findings detected.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Your system looks secure.',
                style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5))),
          ],
        ),
      );
    }

    // Group by severity: critical → high → medium → low → info
    const order = ['critical', 'high', 'medium', 'low', 'info'];
    final sorted = List<Finding>.from(_findings)
      ..sort((a, b) =>
          order.indexOf(a.severity).compareTo(order.indexOf(b.severity)));

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: sorted.length,
      itemBuilder: (context, i) => _FindingCard(finding: sorted[i]),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

/// Internal widget showing a styled security score band badge (e.g., Excellent, Good, Fair, At Risk).
class _ScoreBand extends StatelessWidget {
  final int score;
  const _ScoreBand({required this.score});

  @override
  Widget build(BuildContext context) {
    String label;
    Color color;
    if (score >= 90) {
      label = 'Excellent';
      color = const Color(0xFF4CAF50);
    } else if (score >= 75) {
      label = 'Good';
      color = Colors.lightGreen;
    } else if (score >= 50) {
      label = 'Fair';
      color = Colors.orange;
    } else {
      label = 'At Risk';
      color = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}

/// Simple custom-painted sparkline — no external chart dependency needed.
/// Sparkline widget visualizing security scores trend over the last 7 scans.
class _ScoreTrendSparkline extends StatelessWidget {
  final List<int> scores;
  final Color color;
  const _ScoreTrendSparkline({required this.scores, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Last ${scores.length} scans',
            style: TextStyle(
                fontSize: 11,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5))),
        const SizedBox(height: 4),
        SizedBox(
          height: 32,
          width: 160,
          child: CustomPaint(painter: _SparklinePainter(scores, color)),
        ),
      ],
    );
  }
}

/// Custom painter to draw the score trend sparkline graph.
class _SparklinePainter extends CustomPainter {
  final List<int> scores;
  final Color color;
  _SparklinePainter(this.scores, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.length < 2) return;
    final min = scores.reduce((a, b) => a < b ? a : b).toDouble();
    final max = scores.reduce((a, b) => a > b ? a : b).toDouble();
    final range = (max - min).abs() < 1 ? 1.0 : max - min;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (var i = 0; i < scores.length; i++) {
      final x = i / (scores.length - 1) * size.width;
      final y = size.height - ((scores[i] - min) / range * size.height);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);

    // Dot at latest value
    final lastX = size.width;
    final lastY = size.height - ((scores.last - min) / range * size.height);
    canvas.drawCircle(Offset(lastX, lastY), 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.scores != scores || old.color != color;
}

/// A styled card widget representing a single security finding in the list.
class _FindingCard extends StatelessWidget {
  final Finding finding;
  const _FindingCard({required this.finding});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _iconForSeverity(finding.severity);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(finding.title,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            children: [
              _SeverityPill(severity: finding.severity, color: color),
              const SizedBox(width: 8),
              Text(finding.domain,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5))),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => context.push('/finding', extra: finding),
      ),
    );
  }

  (IconData, Color) _iconForSeverity(String severity) => switch (severity) {
        'critical' => (Icons.error, Colors.red),
        'high' => (Icons.warning_amber_rounded, Colors.orange),
        'medium' => (Icons.security, const Color(0xFFFFB300)),
        'low' => (Icons.info_outline, Colors.blue),
        _ => (Icons.circle_outlined, Colors.grey),
      };
}

/// A styled badge pill highlighting the finding severity level.
class _SeverityPill extends StatelessWidget {
  final String severity;
  final Color color;
  const _SeverityPill({required this.severity, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.8),
      ),
      child: Text(
        severity.toUpperCase(),
        style:
            TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
