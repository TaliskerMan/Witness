import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:witness/core/models/finding.dart';
import 'package:witness/core/services/providers.dart';
import 'package:witness/ui/finding_detail/remediation_confirmation_sheet.dart';

// ──────────────────────────────────────────────────────────────────────────────
// Route factory
// ──────────────────────────────────────────────────────────────────────────────

/// Consumer widget rendering the details page for a specific security finding.
///
/// Surfaces plain-English risk explanations, command remediation notes,
/// and options to mark resolved, suppress, or apply a fix.
class FindingDetailScreen extends ConsumerStatefulWidget {
  const FindingDetailScreen({required this.finding, super.key});
  final Finding finding;

  /// Routes the user to the correct detail screen for a given finding.
  static Widget forFinding(Finding finding) {
    return FindingDetailScreen(finding: finding);
  }

  @override
  ConsumerState<FindingDetailScreen> createState() =>
      _FindingDetailScreenState();
}

class _FindingDetailScreenState extends ConsumerState<FindingDetailScreen> {
  String _status = 'open'; // tracks optimistic UI state

  @override
  void initState() {
    super.initState();
    _status = widget.finding.status;
    _loadPersistedStatus();
  }

  /// Look up the most-recent DB record for this finding key so the badge
  /// reflects any previous resolution even before the next full scan.
  Future<void> _loadPersistedStatus() async {
    final repo = ref.read(scanRepositoryProvider);
    final record = await repo.latestRecordForKey(widget.finding.findingKey);
    if (record != null && mounted) {
      setState(() => _status = record.status);
    }
  }

  // ── Actions ──────────────────────────────────────────────────────────────

  Future<void> _markResolved() async {
    final repo = ref.read(scanRepositoryProvider);
    final record = await repo.latestRecordForKey(widget.finding.findingKey);
    if (record == null) {
      _showSnack('Finding not yet in database. Run a scan first.');
      return;
    }

    await repo.updateFindingStatus(
      findingId: record.id,
      newStatus: 'resolved',
      actionTaken: 'User marked as resolved',
    );

    setState(() => _status = 'resolved');
    if (mounted) _showSnack('Marked as resolved.');
  }

  Future<void> _suppress() async {
    final reason = await _showSuppressDialog();
    if (reason == null) return; // user cancelled

    final repo = ref.read(scanRepositoryProvider);
    final record = await repo.latestRecordForKey(widget.finding.findingKey);
    if (record == null) {
      _showSnack('Finding not yet in database. Run a scan first.');
      return;
    }

    await repo.updateFindingStatus(
      findingId: record.id,
      newStatus: 'suppressed',
      actionTaken: 'User suppressed finding',
      reason: reason,
    );

    setState(() => _status = 'suppressed');
    if (mounted) {
      _showSnack('Finding suppressed. It will reappear if detected again.');
    }
  }

  Future<void> _reopen() async {
    final repo = ref.read(scanRepositoryProvider);
    final record = await repo.latestRecordForKey(widget.finding.findingKey);
    if (record == null) return;

    await repo.updateFindingStatus(
      findingId: record.id,
      newStatus: 'open',
      actionTaken: 'User reopened finding',
    );

    setState(() => _status = 'open');
    if (mounted) _showSnack('Finding reopened.');
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<String?> _showSuppressDialog() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Suppress Finding'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This finding will be excluded from your score but remain visible '
              'in history with a "Suppressed" badge.\n\n'
              'If the same finding is detected in a future scan it will '
              'automatically reappear as "Recurred".',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                border: OutlineInputBorder(),
                hintText: 'e.g. accepted risk, mitigated elsewhere',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(
              controller.text.isEmpty ? 'No reason given' : controller.text,
            ),
            child: const Text('Suppress'),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final finding = widget.finding;
    final isActionable = _status == 'open' || _status == 'recurred';
    final isSuppressed = _status == 'suppressed';
    final isResolved = _status == 'resolved';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Finding Details'),
        actions: [
          if (isSuppressed || isResolved)
            TextButton.icon(
              icon: const Icon(Icons.lock_open, size: 16),
              label: const Text('Reopen'),
              onPressed: _reopen,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title row with badges ─────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SeverityBadge(finding.severity),
                const SizedBox(width: 10),
                if (_status != 'open') _StatusBadge(status: _status),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              finding.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),

            // ── Description ───────────────────────────────────────────
            const SizedBox(height: 24),
            const _SectionHeader('Description'),
            const SizedBox(height: 8),
            Text(
              finding.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),

            // ── Why it matters ────────────────────────────────────────
            const SizedBox(height: 24),
            const _SectionHeader('Why it matters'),
            const SizedBox(height: 8),
            Text(
              finding.whyItMatters.isEmpty
                  ? 'No additional context provided.'
                  : finding.whyItMatters,
              style: Theme.of(context).textTheme.bodyLarge,
            ),

            // ── Fix notes ─────────────────────────────────────────────
            if (finding.fixNotes != null) ...[
              const SizedBox(height: 24),
              const _SectionHeader('Recommended action'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  finding.fixNotes!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],

            // ── Raw evidence ──────────────────────────────────────────
            if (finding.rawEvidence != null) ...[
              const SizedBox(height: 24),
              const _SectionHeader('Evidence'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  finding.rawEvidence!,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ],

            // ── Auto-Fix button (if fixCommand present) ───────────────
            if (finding.fixCommand != null && isActionable) ...[
              const SizedBox(height: 32),
              Center(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.build),
                  label: const Text('Apply Fix'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final fixed = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) =>
                          RemediationConfirmationSheet(finding: finding),
                    );

                    if (fixed == true) {
                      await _markResolved();
                      if (mounted) {
                        navigator.pop();
                      }
                    }
                  },
                ),
              ),
            ],

            // ── Lifecycle action buttons ──────────────────────────────
            if (isActionable) ...[
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Mark Resolved'),
                      onPressed: _markResolved,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.visibility_off_outlined, size: 18),
                      label: const Text('Suppress'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                      ),
                      onPressed: _suppress,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '"Mark Resolved" records that you\'ve fixed this manually. '
                '"Suppress" keeps it visible in history but excludes it from your score.',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────

/// Internal widget rendering a bold header title for detail screen sections.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      );
}

/// Styled badge rendering the finding's severity level.
class _SeverityBadge extends StatelessWidget {
  const _SeverityBadge(this.severity);
  final String severity;

  @override
  Widget build(BuildContext context) {
    final color = switch (severity) {
      'critical' => Colors.red,
      'high' => Colors.orange,
      'medium' => const Color(0xFFFFB300),
      _ => Colors.blue,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        severity.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

/// Styled badge rendering the finding's current lifecycle status (e.g. resolved, suppressed, recurred).
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'resolved' => ('Resolved', const Color(0xFF4CAF50)),
      'suppressed' => ('Suppressed', Colors.grey),
      'recurred' => ('Recurred', Colors.deepOrange),
      _ => ('Open', Colors.blue),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
