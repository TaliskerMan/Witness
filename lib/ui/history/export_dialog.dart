import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import 'package:witness/core/db/database.dart';
import 'package:witness/core/services/providers.dart';
import 'package:witness/core/services/report_service.dart';

/// Shows the PDF export dialog for a given scan.
///
/// Usage:
/// ```dart
/// await showExportDialog(context, ref, scan);
/// ```
Future<void> showExportDialog(
  BuildContext context,
  WidgetRef ref,
  ScanRecord scan,
) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _ExportSheet(scan: scan, ref: ref),
  );
}

// ── Bottom sheet ──────────────────────────────────────────────────────────────

/// Internal widget rendering the bottom sheet to configure and execute PDF report export.
class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.scan, required this.ref});
  final ScanRecord scan;
  final WidgetRef ref;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  bool _includeEvidence = false;
  bool _generating = false;
  File? _outputFile;
  String? _error;

  Future<void> _generate() async {
    setState(() {
      _generating = true;
      _error = null;
      _outputFile = null;
    });

    try {
      final repo = widget.ref.read(scanRepositoryProvider);
      final findings = await repo.findingsForScan(widget.scan.id);

      final service = ReportService();
      final file = await service.generate(
        scan: widget.scan,
        findings: findings,
        includeEvidence: _includeEvidence,
      );

      setState(() {
        _outputFile = file;
        _generating = false;
      });
    } catch (error) {
      setState(() {
        _error = error.toString();
        _generating = false;
      });
    }
  }

  Future<void> _print() async {
    if (_outputFile == null) return;
    await Printing.sharePdf(
      bytes: await _outputFile!.readAsBytes(),
      filename: _outputFile!.uri.pathSegments.last,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('dd MMM yyyy · HH:mm').format(widget.scan.startedAt);
    final score = widget.scan.score ?? 100;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────
          Row(
            children: [
              const Icon(Icons.picture_as_pdf, size: 28),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Export PDF Report',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _ScoreBadge(score: score),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),

          // ── Options ──────────────────────────────────────────────────
          Text(
            'Report Options',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include raw evidence'),
            subtitle:
                const Text('Appends the raw command output for each finding. '
                    'Useful for technical audits; omit for executive reports.'),
            value: _includeEvidence,
            onChanged: _generating
                ? null
                : (value) => setState(() => _includeEvidence = value),
          ),
          const SizedBox(height: 16),

          // ── Status / error ───────────────────────────────────────────
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
            ),

          if (_outputFile != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _outputFile!.path,
                      style: const TextStyle(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // ── Action buttons ───────────────────────────────────────────
          if (_outputFile == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: _generating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf),
                label: Text(_generating ? 'Generating…' : 'Generate PDF'),
                onPressed: _generating ? null : _generate,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Share / Print'),
                    onPressed: _print,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Regenerate'),
                    onPressed: _generate,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Internal widget rendering a styled circular score indicator.
class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    final color = score >= 90
        ? const Color(0xFF4CAF50)
        : score >= 75
            ? Colors.lightGreen
            : score >= 50
                ? Colors.orange
                : Colors.red;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        color: color.withValues(alpha: 0.1),
      ),
      child: Center(
        child: Text(
          '$score',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
