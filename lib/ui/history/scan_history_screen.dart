import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:witness/core/db/database.dart';
import 'package:witness/core/services/providers.dart';
import 'package:witness/ui/history/export_dialog.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final FutureProvider<List<ScanRecord>> _historyProvider =
    FutureProvider.autoDispose<List<ScanRecord>>((ref) async {
  return ref.watch(scanRepositoryProvider).recentScans(limit: 30);
});

final _findingsForScanProvider =
    FutureProvider.autoDispose.family<List<FindingRecord>, int>(
  (ref, scanId) async {
    return ref.watch(scanRepositoryProvider).findingsForScan(scanId);
  },
);

// ── Screen ────────────────────────────────────────────────────────────────────

/// Consumer widget rendering the Scan History timeline screen.
///
/// Displays a list of all past scans stored in the database.
class ScanHistoryScreen extends ConsumerWidget {
  const ScanHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(_historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
      ),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (scans) {
          if (scans.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history,
                    size: 64,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.25),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No scan history yet.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Run a scan from the dashboard to get started.',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: scans.length,
            itemBuilder: (context, index) =>
                _ScanHistoryCard(scan: scans[index]),
          );
        },
      ),
    );
  }
}

// ── Scan card with expandable findings ───────────────────────────────────────

/// Expandable card widget representing a single past scan record.
class _ScanHistoryCard extends ConsumerStatefulWidget {
  const _ScanHistoryCard({required this.scan});
  final ScanRecord scan;

  @override
  ConsumerState<_ScanHistoryCard> createState() => _ScanHistoryCardState();
}

class _ScanHistoryCardState extends ConsumerState<_ScanHistoryCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scan = widget.scan;
    final score = scan.score ?? 100;
    final scoreColor = _colorForScore(score);
    final dateStr = DateFormat('dd MMM yyyy · HH:mm').format(scan.startedAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          // ── Header row ──────────────────────────────────────────────
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  // Score badge
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scoreColor.withValues(alpha: 0.15),
                      border: Border.all(
                        color: scoreColor.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$score',
                        style: TextStyle(
                          color: scoreColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Hostname + date
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          scan.hostname,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        if (scan.osVersion != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            scan.osVersion!,
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Export button
                  IconButton(
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                    tooltip: 'Export PDF',
                    onPressed: () => showExportDialog(context, ref, scan),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
          ),

          // ── Findings expansion ──────────────────────────────────────
          if (_expanded) _FindingsExpansion(scanId: scan.id),
        ],
      ),
    );
  }

  Color _colorForScore(int score) {
    if (score >= 90) return const Color(0xFF4CAF50);
    if (score >= 75) return Colors.lightGreen;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }
}

/// Expanded sub-list loading and showing all findings belonging to a specific scan.
class _FindingsExpansion extends ConsumerWidget {
  const _FindingsExpansion({required this.scanId});
  final int scanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final findingsAsync = ref.watch(_findingsForScanProvider(scanId));

    return findingsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error loading findings: $e'),
      ),
      data: (findings) {
        if (findings.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text(
              'No findings recorded for this scan.',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          );
        }

        const order = ['critical', 'high', 'medium', 'low', 'info'];
        final sorted = List<FindingRecord>.from(findings)
          ..sort(
            (a, b) =>
                order.indexOf(a.severity).compareTo(order.indexOf(b.severity)),
          );

        return Column(
          children: [
            const Divider(height: 1),
            // Summary counts
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: _SeveritySummaryRow(findings: findings),
            ),
            const Divider(height: 1),
            ...sorted.map((f) => _HistoryFindingTile(finding: f)),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

/// Row widget showing aggregated severity count metrics for an expanded scan history card.
class _SeveritySummaryRow extends StatelessWidget {
  const _SeveritySummaryRow({required this.findings});
  final List<FindingRecord> findings;

  @override
  Widget build(BuildContext context) {
    var critical = 0;
    var high = 0;
    var medium = 0;
    var low = 0;
    for (final f in findings) {
      switch (f.severity) {
        case 'critical':
          critical++;
        case 'high':
          high++;
        case 'medium':
          medium++;
        case 'low':
          low++;
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _SevCount(label: 'CRIT', count: critical, color: Colors.red),
        _SevCount(label: 'HIGH', count: high, color: Colors.orange),
        _SevCount(label: 'MED', count: medium, color: const Color(0xFFFFB300)),
        _SevCount(label: 'LOW', count: low, color: Colors.blue),
      ],
    );
  }
}

/// A simple label and count display component for a specific severity category.
class _SevCount extends StatelessWidget {
  const _SevCount({
    required this.label,
    required this.count,
    required this.color,
  });
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            color: count > 0 ? color : Colors.grey,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

/// Tile displaying a single finding row inside the expanded scan card.
class _HistoryFindingTile extends StatelessWidget {
  const _HistoryFindingTile({required this.finding});
  final FindingRecord finding;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _iconForSeverity(finding.severity);

    Widget? statusBadge;
    if (finding.status == 'suppressed') {
      statusBadge = const _StatusBadge(label: 'Suppressed', color: Colors.grey);
    } else if (finding.status == 'resolved') {
      statusBadge =
          const _StatusBadge(label: 'Resolved', color: Color(0xFF4CAF50));
    } else if (finding.status == 'recurred') {
      statusBadge =
          const _StatusBadge(label: 'Recurred', color: Colors.deepOrange);
    }

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Icon(icon, color: color, size: 18),
      title: Text(
        finding.title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
      trailing: statusBadge,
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

/// Styled status badge showing whether a historic finding is suppressed, resolved, or recurred.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
