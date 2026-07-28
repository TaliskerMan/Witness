import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:witness/core/db/database.dart';

/// Generates a Witness security audit PDF report for a given scan.
///
/// Call [generate] with the scan record and its findings. The PDF is written
/// to the user's Documents folder and the [File] is returned.
///
/// [includeEvidence] controls whether raw evidence strings are appended
/// below each finding — this is the optional toggle from the export dialog.
class ReportService {
  // ── Severity colours (PDF) ───────────────────────────────────────────────
  static const _critical = PdfColor.fromInt(0xFFE53935);
  static const _high = PdfColor.fromInt(0xFFFB8C00);
  static const _medium = PdfColor.fromInt(0xFFFDD835);
  static const _low = PdfColor.fromInt(0xFF1E88E5);
  static const _info = PdfColor.fromInt(0xFF757575);
  static const _brandPrimary = PdfColor.fromInt(0xFF7C4DFF);
  static const _bgDark = PdfColor.fromInt(0xFF1E1E2C);
  static const PdfColor _textLight = PdfColors.white;
  static const _textBody = PdfColor.fromInt(0xFF212121);
  static const _textMuted = PdfColor.fromInt(0xFF757575);
  static const _cardBg = PdfColor.fromInt(0xFFF8F9FA);
  static const _divider = PdfColor.fromInt(0xFFE0E0E0);

  // ── Public ────────────────────────────────────────────────────────────────

  /// Generates the PDF security audit report file and writes it to disk.
  Future<File> generate({
    required ScanRecord scan,
    required List<FindingRecord> findings,
    required bool includeEvidence,
  }) async {
    final pdf = pw.Document(
      title: 'Witness Security Report',
      author: 'Witness',
    );

    // Sort findings: critical → high → medium → low → info
    const order = ['critical', 'high', 'medium', 'low', 'info'];
    final sorted = List<FindingRecord>.from(findings)
      ..sort(
        (a, b) =>
            order.indexOf(a.severity).compareTo(order.indexOf(b.severity)),
      );

    // Group by domain for the detail section
    final byDomain = <String, List<FindingRecord>>{};
    for (final f in sorted) {
      byDomain.putIfAbsent(f.domain, () => []).add(f);
    }

    // Count severities
    final counts = _SeverityCounts.from(findings);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (ctx) => _buildHeader(scan),
        footer: _buildFooter,
        build: (ctx) => [
          _buildSummarySection(scan, counts),
          pw.SizedBox(height: 24),
          _buildSeverityBar(counts, findings.length),
          pw.SizedBox(height: 28),
          ..._buildDomainSections(byDomain, includeEvidence),
        ],
      ),
    );

    final file = await _outputFile(scan);
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  // ── Page header ───────────────────────────────────────────────────────────

  pw.Widget _buildHeader(ScanRecord scan) {
    final dateStr = DateFormat('dd MMM yyyy · HH:mm').format(scan.startedAt);
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border:
            pw.Border(bottom: pw.BorderSide(color: _brandPrimary, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Witness',
                style: const pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: _brandPrimary,
                ),
              ),
              pw.Text(
                'Linux Security Audit Report',
                style: const pw.TextStyle(fontSize: 11, color: _textMuted),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                scan.hostname,
                style: const pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              pw.Text(
                dateStr,
                style: const pw.TextStyle(fontSize: 10, color: _textMuted),
              ),
              if (scan.osVersion != null)
                pw.Text(
                  scan.osVersion!,
                  style: const pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Page footer ───────────────────────────────────────────────────────────

  pw.Widget _buildFooter(pw.Context ctx) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _divider, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Generated by Witness',
            style: const pw.TextStyle(fontSize: 8, color: _textMuted),
          ),
          pw.Text(
            'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _textMuted),
          ),
        ],
      ),
    );
  }

  // ── Summary box ───────────────────────────────────────────────────────────

  pw.Widget _buildSummarySection(ScanRecord scan, _SeverityCounts counts) {
    final score = scan.score ?? 100;
    final scoreColor = score >= 90
        ? PdfColors.green
        : score >= 75
            ? PdfColors.lightGreen
            : score >= 50
                ? PdfColors.orange
                : _critical;

    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: _bgDark,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        children: [
          // Score circle
          pw.Container(
            width: 72,
            height: 72,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              border: pw.Border.all(color: scoreColor, width: 3),
            ),
            child: pw.Center(
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(
                    '$score',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: scoreColor,
                    ),
                  ),
                  pw.Text(
                    '/ 100',
                    style: const pw.TextStyle(fontSize: 8, color: _textLight),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(width: 24),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Security Score',
                  style: const pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: _textLight,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _scorePill('Critical', counts.critical, _critical),
                    _scorePill('High', counts.high, _high),
                    _scorePill('Medium', counts.medium, _medium),
                    _scorePill('Low', counts.low, _low),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _scorePill(String label, int count, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(
          '$count',
          style: pw.TextStyle(
            fontSize: 20,
            fontWeight: pw.FontWeight.bold,
            color: color,
          ),
        ),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 9, color: _textLight),
        ),
      ],
    );
  }

  // ── Severity bar ──────────────────────────────────────────────────────────

  pw.Widget _buildSeverityBar(_SeverityCounts counts, int total) {
    if (total == 0) return pw.SizedBox.shrink();

    double frac(int n) => total > 0 ? n / total : 0;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Finding Distribution',
          style:
              const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13),
        ),
        pw.SizedBox(height: 8),
        pw.ClipRRect(
          horizontalRadius: 4,
          verticalRadius: 4,
          child: pw.Row(
            children: [
              if (counts.critical > 0)
                pw.Expanded(
                  flex: (frac(counts.critical) * 100).round(),
                  child: pw.Container(height: 12, color: _critical),
                ),
              if (counts.high > 0)
                pw.Expanded(
                  flex: (frac(counts.high) * 100).round(),
                  child: pw.Container(height: 12, color: _high),
                ),
              if (counts.medium > 0)
                pw.Expanded(
                  flex: (frac(counts.medium) * 100).round(),
                  child: pw.Container(height: 12, color: _medium),
                ),
              if (counts.low > 0)
                pw.Expanded(
                  flex: (frac(counts.low) * 100).round(),
                  child: pw.Container(height: 12, color: _low),
                ),
              if (counts.info > 0)
                pw.Expanded(
                  flex: (frac(counts.info) * 100).round(),
                  child: pw.Container(height: 12, color: _info),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Domain sections ───────────────────────────────────────────────────────

  List<pw.Widget> _buildDomainSections(
    Map<String, List<FindingRecord>> byDomain,
    bool includeEvidence,
  ) {
    final widgets = <pw.Widget>[];

    for (final entry in byDomain.entries) {
      widgets.add(
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Domain header
            pw.Container(
              width: double.infinity,
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: pw.BoxDecoration(
                color: _brandPrimary,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                entry.key,
                style: const pw.TextStyle(
                  color: _textLight,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            ...entry.value.map((f) => _buildFindingRow(f, includeEvidence)),
            pw.SizedBox(height: 16),
          ],
        ),
      );
    }
    return widgets;
  }

  pw.Widget _buildFindingRow(FindingRecord f, bool includeEvidence) {
    final sevColor = _colorForSeverity(f.severity);
    final statusLabel = switch (f.status) {
      'resolved' => ' · RESOLVED',
      'suppressed' => ' · SUPPRESSED',
      'recurred' => ' · RECURRED',
      _ => '',
    };

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _cardBg,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border(left: pw.BorderSide(color: sevColor, width: 4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: pw.BoxDecoration(
                  color: sevColor.shade(0.15),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  f.severity.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: sevColor,
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: pw.Text(
                  f.title + statusLabel,
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            f.description,
            style: const pw.TextStyle(fontSize: 10, color: _textBody),
          ),
          if (f.fixNotes != null) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              'Recommended: ${f.fixNotes}',
              style: const pw.TextStyle(
                fontSize: 9,
                color: _textMuted,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
          ],
          if (includeEvidence && f.rawEvidence != null) ...[
            pw.SizedBox(height: 6),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFEEEEEE),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                // H-05: Strip control characters before embedding into the PDF.
                // Raw evidence from system commands may contain ANSI escape
                // sequences, null bytes, or other C0/C1 control characters that
                // confuse PDF renderers or could be used for injection in viewers
                // that process embedded scripts.
                _sanitizeEvidence(f.rawEvidence!),
                style: const pw.TextStyle(
                  fontSize: 8,
                  fontStyle: pw.FontStyle.italic,
                  color: _textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  PdfColor _colorForSeverity(String s) => switch (s) {
        'critical' => _critical,
        'high' => _high,
        'medium' => _medium,
        'low' => _low,
        _ => _info,
      };

  // ── H-05: Evidence sanitization ───────────────────────────────────────────

  /// Strips control characters from raw evidence before embedding in PDF.
  ///
  /// Removes:
  /// - C0 control characters (U+0000–U+001F) except newline (\n) and tab (\t)
  /// - C1 control characters (U+007F–U+009F)
  /// - ANSI escape sequences (ESC [ … m  and similar)
  /// - Null bytes
  ///
  /// Preserves printable ASCII, tab, newline, and all Unicode above U+00A0.
  static String _sanitizeEvidence(String raw) {
    // Remove ANSI escape sequences first.
    final noAnsi =
        raw.replaceAll(RegExp(r'\x1B(?:[@-Z\\-_]|\[[0-?]*[ -/]*[@-~])'), '');
    // Remove remaining control characters, preserving \n and \t.
    return noAnsi.replaceAll(
      RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\x9F]'),
      '',
    );
  }

  Future<File> _outputFile(ScanRecord scan) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'Witness', 'reports'));
    await folder.create(recursive: true);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(scan.startedAt);
    return File(p.join(folder.path, 'witness_report_$stamp.pdf'));
  }
}

// ── Internal helper ───────────────────────────────────────────────────────────

/// Internal value object containing aggregate count metrics grouped by severity levels.
class _SeverityCounts {
  /// Creates a new constant [_SeverityCounts] instance.
  const _SeverityCounts({
    required this.critical,
    required this.high,
    required this.medium,
    required this.low,
    required this.info,
  });

  /// Compiles severity counts from a raw list of [FindingRecord] objects.
  factory _SeverityCounts.from(List<FindingRecord> findings) {
    var criticalCount = 0;
    var highCount = 0;
    var mediumCount = 0;
    var lowCount = 0;
    var infoCount = 0;
    for (final f in findings) {
      switch (f.severity) {
        case 'critical':
          criticalCount++;
        case 'high':
          highCount++;
        case 'medium':
          mediumCount++;
        case 'low':
          lowCount++;
        default:
          infoCount++;
      }
    }
    return _SeverityCounts(
        critical: criticalCount,
        high: highCount,
        medium: mediumCount,
        low: lowCount,
        info: infoCount);
  }
  final int critical;
  final int high;
  final int medium;
  final int low;
  final int info;
}
