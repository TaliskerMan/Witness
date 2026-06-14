/// A standard model representing a specific security finding.
///
/// It aggregates properties detailing the vulnerability, severity, remediation, and status.
class Finding {
  final int? id;
  final int? scanId;
  final String domain;
  final String severity;
  final String findingKey;
  final String title;
  final String description;
  final String whyItMatters;
  final String? rawEvidence;
  final String? fixCommand;
  final String? fixNotes;
  final String status;
  final DateTime createdAt;

  /// Creates a new [Finding] instance.
  Finding({
    this.id,
    this.scanId,
    required this.domain,
    required this.severity,
    required this.findingKey,
    required this.title,
    required this.description,
    required this.whyItMatters,
    this.rawEvidence,
    this.fixCommand,
    this.fixNotes,
    this.status = 'open',
    required this.createdAt,
  });

  /// Creates a copy of this [Finding] with the given fields replaced by the new values.
  Finding copyWith({
    int? id,
    int? scanId,
    String? domain,
    String? severity,
    String? findingKey,
    String? title,
    String? description,
    String? whyItMatters,
    String? rawEvidence,
    String? fixCommand,
    String? fixNotes,
    String? status,
    DateTime? createdAt,
  }) {
    return Finding(
      id: id ?? this.id,
      scanId: scanId ?? this.scanId,
      domain: domain ?? this.domain,
      severity: severity ?? this.severity,
      findingKey: findingKey ?? this.findingKey,
      title: title ?? this.title,
      description: description ?? this.description,
      whyItMatters: whyItMatters ?? this.whyItMatters,
      rawEvidence: rawEvidence ?? this.rawEvidence,
      fixCommand: fixCommand ?? this.fixCommand,
      fixNotes: fixNotes ?? this.fixNotes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
