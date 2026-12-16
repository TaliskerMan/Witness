// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ScansTable extends Scans with TableInfo<$ScansTable, ScanRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
      'started_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _finishedAtMeta =
      const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
      'finished_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
      'score', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _hostnameMeta =
      const VerificationMeta('hostname');
  @override
  late final GeneratedColumn<String> hostname = GeneratedColumn<String>(
      'hostname', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _osVersionMeta =
      const VerificationMeta('osVersion');
  @override
  late final GeneratedColumn<String> osVersion = GeneratedColumn<String>(
      'os_version', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kernelMeta = const VerificationMeta('kernel');
  @override
  late final GeneratedColumn<String> kernel = GeneratedColumn<String>(
      'kernel', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _triggeredByMeta =
      const VerificationMeta('triggeredBy');
  @override
  late final GeneratedColumn<String> triggeredBy = GeneratedColumn<String>(
      'triggered_by', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        startedAt,
        finishedAt,
        score,
        hostname,
        osVersion,
        kernel,
        triggeredBy
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scans';
  @override
  VerificationContext validateIntegrity(Insertable<ScanRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
          _finishedAtMeta,
          finishedAt.isAcceptableOrUnknown(
              data['finished_at']!, _finishedAtMeta));
    }
    if (data.containsKey('score')) {
      context.handle(
          _scoreMeta, score.isAcceptableOrUnknown(data['score']!, _scoreMeta));
    }
    if (data.containsKey('hostname')) {
      context.handle(_hostnameMeta,
          hostname.isAcceptableOrUnknown(data['hostname']!, _hostnameMeta));
    } else if (isInserting) {
      context.missing(_hostnameMeta);
    }
    if (data.containsKey('os_version')) {
      context.handle(_osVersionMeta,
          osVersion.isAcceptableOrUnknown(data['os_version']!, _osVersionMeta));
    }
    if (data.containsKey('kernel')) {
      context.handle(_kernelMeta,
          kernel.isAcceptableOrUnknown(data['kernel']!, _kernelMeta));
    }
    if (data.containsKey('triggered_by')) {
      context.handle(
          _triggeredByMeta,
          triggeredBy.isAcceptableOrUnknown(
              data['triggered_by']!, _triggeredByMeta));
    } else if (isInserting) {
      context.missing(_triggeredByMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScanRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScanRecord(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}started_at'])!,
      finishedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}finished_at']),
      score: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}score']),
      hostname: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}hostname'])!,
      osVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}os_version']),
      kernel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kernel']),
      triggeredBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}triggered_by'])!,
    );
  }

  @override
  $ScansTable createAlias(String alias) {
    return $ScansTable(attachedDatabase, alias);
  }
}

class ScanRecord extends DataClass implements Insertable<ScanRecord> {
  final int id;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int? score;
  final String hostname;
  final String? osVersion;
  final String? kernel;
  final String triggeredBy;
  const ScanRecord(
      {required this.id,
      required this.startedAt,
      this.finishedAt,
      this.score,
      required this.hostname,
      this.osVersion,
      this.kernel,
      required this.triggeredBy});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    if (!nullToAbsent || score != null) {
      map['score'] = Variable<int>(score);
    }
    map['hostname'] = Variable<String>(hostname);
    if (!nullToAbsent || osVersion != null) {
      map['os_version'] = Variable<String>(osVersion);
    }
    if (!nullToAbsent || kernel != null) {
      map['kernel'] = Variable<String>(kernel);
    }
    map['triggered_by'] = Variable<String>(triggeredBy);
    return map;
  }

  ScansCompanion toCompanion(bool nullToAbsent) {
    return ScansCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      score:
          score == null && nullToAbsent ? const Value.absent() : Value(score),
      hostname: Value(hostname),
      osVersion: osVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(osVersion),
      kernel:
          kernel == null && nullToAbsent ? const Value.absent() : Value(kernel),
      triggeredBy: Value(triggeredBy),
    );
  }

  factory ScanRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScanRecord(
      id: serializer.fromJson<int>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      score: serializer.fromJson<int?>(json['score']),
      hostname: serializer.fromJson<String>(json['hostname']),
      osVersion: serializer.fromJson<String?>(json['osVersion']),
      kernel: serializer.fromJson<String?>(json['kernel']),
      triggeredBy: serializer.fromJson<String>(json['triggeredBy']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'score': serializer.toJson<int?>(score),
      'hostname': serializer.toJson<String>(hostname),
      'osVersion': serializer.toJson<String?>(osVersion),
      'kernel': serializer.toJson<String?>(kernel),
      'triggeredBy': serializer.toJson<String>(triggeredBy),
    };
  }

  ScanRecord copyWith(
          {int? id,
          DateTime? startedAt,
          Value<DateTime?> finishedAt = const Value.absent(),
          Value<int?> score = const Value.absent(),
          String? hostname,
          Value<String?> osVersion = const Value.absent(),
          Value<String?> kernel = const Value.absent(),
          String? triggeredBy}) =>
      ScanRecord(
        id: id ?? this.id,
        startedAt: startedAt ?? this.startedAt,
        finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
        score: score.present ? score.value : this.score,
        hostname: hostname ?? this.hostname,
        osVersion: osVersion.present ? osVersion.value : this.osVersion,
        kernel: kernel.present ? kernel.value : this.kernel,
        triggeredBy: triggeredBy ?? this.triggeredBy,
      );
  ScanRecord copyWithCompanion(ScansCompanion data) {
    return ScanRecord(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt:
          data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
      score: data.score.present ? data.score.value : this.score,
      hostname: data.hostname.present ? data.hostname.value : this.hostname,
      osVersion: data.osVersion.present ? data.osVersion.value : this.osVersion,
      kernel: data.kernel.present ? data.kernel.value : this.kernel,
      triggeredBy:
          data.triggeredBy.present ? data.triggeredBy.value : this.triggeredBy,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScanRecord(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('score: $score, ')
          ..write('hostname: $hostname, ')
          ..write('osVersion: $osVersion, ')
          ..write('kernel: $kernel, ')
          ..write('triggeredBy: $triggeredBy')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startedAt, finishedAt, score, hostname,
      osVersion, kernel, triggeredBy);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScanRecord &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.score == this.score &&
          other.hostname == this.hostname &&
          other.osVersion == this.osVersion &&
          other.kernel == this.kernel &&
          other.triggeredBy == this.triggeredBy);
}

class ScansCompanion extends UpdateCompanion<ScanRecord> {
  final Value<int> id;
  final Value<DateTime> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<int?> score;
  final Value<String> hostname;
  final Value<String?> osVersion;
  final Value<String?> kernel;
  final Value<String> triggeredBy;
  const ScansCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.score = const Value.absent(),
    this.hostname = const Value.absent(),
    this.osVersion = const Value.absent(),
    this.kernel = const Value.absent(),
    this.triggeredBy = const Value.absent(),
  });
  ScansCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startedAt,
    this.finishedAt = const Value.absent(),
    this.score = const Value.absent(),
    required String hostname,
    this.osVersion = const Value.absent(),
    this.kernel = const Value.absent(),
    required String triggeredBy,
  })  : startedAt = Value(startedAt),
        hostname = Value(hostname),
        triggeredBy = Value(triggeredBy);
  static Insertable<ScanRecord> custom({
    Expression<int>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<int>? score,
    Expression<String>? hostname,
    Expression<String>? osVersion,
    Expression<String>? kernel,
    Expression<String>? triggeredBy,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (score != null) 'score': score,
      if (hostname != null) 'hostname': hostname,
      if (osVersion != null) 'os_version': osVersion,
      if (kernel != null) 'kernel': kernel,
      if (triggeredBy != null) 'triggered_by': triggeredBy,
    });
  }

  ScansCompanion copyWith(
      {Value<int>? id,
      Value<DateTime>? startedAt,
      Value<DateTime?>? finishedAt,
      Value<int?>? score,
      Value<String>? hostname,
      Value<String?>? osVersion,
      Value<String?>? kernel,
      Value<String>? triggeredBy}) {
    return ScansCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      score: score ?? this.score,
      hostname: hostname ?? this.hostname,
      osVersion: osVersion ?? this.osVersion,
      kernel: kernel ?? this.kernel,
      triggeredBy: triggeredBy ?? this.triggeredBy,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (hostname.present) {
      map['hostname'] = Variable<String>(hostname.value);
    }
    if (osVersion.present) {
      map['os_version'] = Variable<String>(osVersion.value);
    }
    if (kernel.present) {
      map['kernel'] = Variable<String>(kernel.value);
    }
    if (triggeredBy.present) {
      map['triggered_by'] = Variable<String>(triggeredBy.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScansCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('score: $score, ')
          ..write('hostname: $hostname, ')
          ..write('osVersion: $osVersion, ')
          ..write('kernel: $kernel, ')
          ..write('triggeredBy: $triggeredBy')
          ..write(')'))
        .toString();
  }
}

class $FindingsTable extends Findings
    with TableInfo<$FindingsTable, FindingRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FindingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _scanIdMeta = const VerificationMeta('scanId');
  @override
  late final GeneratedColumn<int> scanId = GeneratedColumn<int>(
      'scan_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES scans (id)'));
  static const VerificationMeta _domainMeta = const VerificationMeta('domain');
  @override
  late final GeneratedColumn<String> domain = GeneratedColumn<String>(
      'domain', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _severityMeta =
      const VerificationMeta('severity');
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
      'severity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _findingKeyMeta =
      const VerificationMeta('findingKey');
  @override
  late final GeneratedColumn<String> findingKey = GeneratedColumn<String>(
      'finding_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _whyItMattersMeta =
      const VerificationMeta('whyItMatters');
  @override
  late final GeneratedColumn<String> whyItMatters = GeneratedColumn<String>(
      'why_it_matters', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _rawEvidenceMeta =
      const VerificationMeta('rawEvidence');
  @override
  late final GeneratedColumn<String> rawEvidence = GeneratedColumn<String>(
      'raw_evidence', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fixCommandMeta =
      const VerificationMeta('fixCommand');
  @override
  late final GeneratedColumn<String> fixCommand = GeneratedColumn<String>(
      'fix_command', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fixNotesMeta =
      const VerificationMeta('fixNotes');
  @override
  late final GeneratedColumn<String> fixNotes = GeneratedColumn<String>(
      'fix_notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('open'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        scanId,
        domain,
        severity,
        findingKey,
        title,
        description,
        whyItMatters,
        rawEvidence,
        fixCommand,
        fixNotes,
        status,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'findings';
  @override
  VerificationContext validateIntegrity(Insertable<FindingRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('scan_id')) {
      context.handle(_scanIdMeta,
          scanId.isAcceptableOrUnknown(data['scan_id']!, _scanIdMeta));
    } else if (isInserting) {
      context.missing(_scanIdMeta);
    }
    if (data.containsKey('domain')) {
      context.handle(_domainMeta,
          domain.isAcceptableOrUnknown(data['domain']!, _domainMeta));
    } else if (isInserting) {
      context.missing(_domainMeta);
    }
    if (data.containsKey('severity')) {
      context.handle(_severityMeta,
          severity.isAcceptableOrUnknown(data['severity']!, _severityMeta));
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('finding_key')) {
      context.handle(
          _findingKeyMeta,
          findingKey.isAcceptableOrUnknown(
              data['finding_key']!, _findingKeyMeta));
    } else if (isInserting) {
      context.missing(_findingKeyMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('why_it_matters')) {
      context.handle(
          _whyItMattersMeta,
          whyItMatters.isAcceptableOrUnknown(
              data['why_it_matters']!, _whyItMattersMeta));
    }
    if (data.containsKey('raw_evidence')) {
      context.handle(
          _rawEvidenceMeta,
          rawEvidence.isAcceptableOrUnknown(
              data['raw_evidence']!, _rawEvidenceMeta));
    }
    if (data.containsKey('fix_command')) {
      context.handle(
          _fixCommandMeta,
          fixCommand.isAcceptableOrUnknown(
              data['fix_command']!, _fixCommandMeta));
    }
    if (data.containsKey('fix_notes')) {
      context.handle(_fixNotesMeta,
          fixNotes.isAcceptableOrUnknown(data['fix_notes']!, _fixNotesMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FindingRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FindingRecord(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      scanId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scan_id'])!,
      domain: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}domain'])!,
      severity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}severity'])!,
      findingKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}finding_key'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      whyItMatters: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}why_it_matters']),
      rawEvidence: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_evidence']),
      fixCommand: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}fix_command']),
      fixNotes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}fix_notes']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $FindingsTable createAlias(String alias) {
    return $FindingsTable(attachedDatabase, alias);
  }
}

class FindingRecord extends DataClass implements Insertable<FindingRecord> {
  final int id;
  final int scanId;
  final String domain;
  final String severity;
  final String findingKey;
  final String title;
  final String description;
  final String? whyItMatters;
  final String? rawEvidence;
  final String? fixCommand;
  final String? fixNotes;
  final String status;
  final DateTime createdAt;
  const FindingRecord(
      {required this.id,
      required this.scanId,
      required this.domain,
      required this.severity,
      required this.findingKey,
      required this.title,
      required this.description,
      this.whyItMatters,
      this.rawEvidence,
      this.fixCommand,
      this.fixNotes,
      required this.status,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['scan_id'] = Variable<int>(scanId);
    map['domain'] = Variable<String>(domain);
    map['severity'] = Variable<String>(severity);
    map['finding_key'] = Variable<String>(findingKey);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || whyItMatters != null) {
      map['why_it_matters'] = Variable<String>(whyItMatters);
    }
    if (!nullToAbsent || rawEvidence != null) {
      map['raw_evidence'] = Variable<String>(rawEvidence);
    }
    if (!nullToAbsent || fixCommand != null) {
      map['fix_command'] = Variable<String>(fixCommand);
    }
    if (!nullToAbsent || fixNotes != null) {
      map['fix_notes'] = Variable<String>(fixNotes);
    }
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FindingsCompanion toCompanion(bool nullToAbsent) {
    return FindingsCompanion(
      id: Value(id),
      scanId: Value(scanId),
      domain: Value(domain),
      severity: Value(severity),
      findingKey: Value(findingKey),
      title: Value(title),
      description: Value(description),
      whyItMatters: whyItMatters == null && nullToAbsent
          ? const Value.absent()
          : Value(whyItMatters),
      rawEvidence: rawEvidence == null && nullToAbsent
          ? const Value.absent()
          : Value(rawEvidence),
      fixCommand: fixCommand == null && nullToAbsent
          ? const Value.absent()
          : Value(fixCommand),
      fixNotes: fixNotes == null && nullToAbsent
          ? const Value.absent()
          : Value(fixNotes),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory FindingRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FindingRecord(
      id: serializer.fromJson<int>(json['id']),
      scanId: serializer.fromJson<int>(json['scanId']),
      domain: serializer.fromJson<String>(json['domain']),
      severity: serializer.fromJson<String>(json['severity']),
      findingKey: serializer.fromJson<String>(json['findingKey']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      whyItMatters: serializer.fromJson<String?>(json['whyItMatters']),
      rawEvidence: serializer.fromJson<String?>(json['rawEvidence']),
      fixCommand: serializer.fromJson<String?>(json['fixCommand']),
      fixNotes: serializer.fromJson<String?>(json['fixNotes']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'scanId': serializer.toJson<int>(scanId),
      'domain': serializer.toJson<String>(domain),
      'severity': serializer.toJson<String>(severity),
      'findingKey': serializer.toJson<String>(findingKey),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'whyItMatters': serializer.toJson<String?>(whyItMatters),
      'rawEvidence': serializer.toJson<String?>(rawEvidence),
      'fixCommand': serializer.toJson<String?>(fixCommand),
      'fixNotes': serializer.toJson<String?>(fixNotes),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FindingRecord copyWith(
          {int? id,
          int? scanId,
          String? domain,
          String? severity,
          String? findingKey,
          String? title,
          String? description,
          Value<String?> whyItMatters = const Value.absent(),
          Value<String?> rawEvidence = const Value.absent(),
          Value<String?> fixCommand = const Value.absent(),
          Value<String?> fixNotes = const Value.absent(),
          String? status,
          DateTime? createdAt}) =>
      FindingRecord(
        id: id ?? this.id,
        scanId: scanId ?? this.scanId,
        domain: domain ?? this.domain,
        severity: severity ?? this.severity,
        findingKey: findingKey ?? this.findingKey,
        title: title ?? this.title,
        description: description ?? this.description,
        whyItMatters:
            whyItMatters.present ? whyItMatters.value : this.whyItMatters,
        rawEvidence: rawEvidence.present ? rawEvidence.value : this.rawEvidence,
        fixCommand: fixCommand.present ? fixCommand.value : this.fixCommand,
        fixNotes: fixNotes.present ? fixNotes.value : this.fixNotes,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
      );
  FindingRecord copyWithCompanion(FindingsCompanion data) {
    return FindingRecord(
      id: data.id.present ? data.id.value : this.id,
      scanId: data.scanId.present ? data.scanId.value : this.scanId,
      domain: data.domain.present ? data.domain.value : this.domain,
      severity: data.severity.present ? data.severity.value : this.severity,
      findingKey:
          data.findingKey.present ? data.findingKey.value : this.findingKey,
      title: data.title.present ? data.title.value : this.title,
      description:
          data.description.present ? data.description.value : this.description,
      whyItMatters: data.whyItMatters.present
          ? data.whyItMatters.value
          : this.whyItMatters,
      rawEvidence:
          data.rawEvidence.present ? data.rawEvidence.value : this.rawEvidence,
      fixCommand:
          data.fixCommand.present ? data.fixCommand.value : this.fixCommand,
      fixNotes: data.fixNotes.present ? data.fixNotes.value : this.fixNotes,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FindingRecord(')
          ..write('id: $id, ')
          ..write('scanId: $scanId, ')
          ..write('domain: $domain, ')
          ..write('severity: $severity, ')
          ..write('findingKey: $findingKey, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('whyItMatters: $whyItMatters, ')
          ..write('rawEvidence: $rawEvidence, ')
          ..write('fixCommand: $fixCommand, ')
          ..write('fixNotes: $fixNotes, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      scanId,
      domain,
      severity,
      findingKey,
      title,
      description,
      whyItMatters,
      rawEvidence,
      fixCommand,
      fixNotes,
      status,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FindingRecord &&
          other.id == this.id &&
          other.scanId == this.scanId &&
          other.domain == this.domain &&
          other.severity == this.severity &&
          other.findingKey == this.findingKey &&
          other.title == this.title &&
          other.description == this.description &&
          other.whyItMatters == this.whyItMatters &&
          other.rawEvidence == this.rawEvidence &&
          other.fixCommand == this.fixCommand &&
          other.fixNotes == this.fixNotes &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class FindingsCompanion extends UpdateCompanion<FindingRecord> {
  final Value<int> id;
  final Value<int> scanId;
  final Value<String> domain;
  final Value<String> severity;
  final Value<String> findingKey;
  final Value<String> title;
  final Value<String> description;
  final Value<String?> whyItMatters;
  final Value<String?> rawEvidence;
  final Value<String?> fixCommand;
  final Value<String?> fixNotes;
  final Value<String> status;
  final Value<DateTime> createdAt;
  const FindingsCompanion({
    this.id = const Value.absent(),
    this.scanId = const Value.absent(),
    this.domain = const Value.absent(),
    this.severity = const Value.absent(),
    this.findingKey = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.whyItMatters = const Value.absent(),
    this.rawEvidence = const Value.absent(),
    this.fixCommand = const Value.absent(),
    this.fixNotes = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FindingsCompanion.insert({
    this.id = const Value.absent(),
    required int scanId,
    required String domain,
    required String severity,
    required String findingKey,
    required String title,
    required String description,
    this.whyItMatters = const Value.absent(),
    this.rawEvidence = const Value.absent(),
    this.fixCommand = const Value.absent(),
    this.fixNotes = const Value.absent(),
    this.status = const Value.absent(),
    required DateTime createdAt,
  })  : scanId = Value(scanId),
        domain = Value(domain),
        severity = Value(severity),
        findingKey = Value(findingKey),
        title = Value(title),
        description = Value(description),
        createdAt = Value(createdAt);
  static Insertable<FindingRecord> custom({
    Expression<int>? id,
    Expression<int>? scanId,
    Expression<String>? domain,
    Expression<String>? severity,
    Expression<String>? findingKey,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? whyItMatters,
    Expression<String>? rawEvidence,
    Expression<String>? fixCommand,
    Expression<String>? fixNotes,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scanId != null) 'scan_id': scanId,
      if (domain != null) 'domain': domain,
      if (severity != null) 'severity': severity,
      if (findingKey != null) 'finding_key': findingKey,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (whyItMatters != null) 'why_it_matters': whyItMatters,
      if (rawEvidence != null) 'raw_evidence': rawEvidence,
      if (fixCommand != null) 'fix_command': fixCommand,
      if (fixNotes != null) 'fix_notes': fixNotes,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FindingsCompanion copyWith(
      {Value<int>? id,
      Value<int>? scanId,
      Value<String>? domain,
      Value<String>? severity,
      Value<String>? findingKey,
      Value<String>? title,
      Value<String>? description,
      Value<String?>? whyItMatters,
      Value<String?>? rawEvidence,
      Value<String?>? fixCommand,
      Value<String?>? fixNotes,
      Value<String>? status,
      Value<DateTime>? createdAt}) {
    return FindingsCompanion(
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

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (scanId.present) {
      map['scan_id'] = Variable<int>(scanId.value);
    }
    if (domain.present) {
      map['domain'] = Variable<String>(domain.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (findingKey.present) {
      map['finding_key'] = Variable<String>(findingKey.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (whyItMatters.present) {
      map['why_it_matters'] = Variable<String>(whyItMatters.value);
    }
    if (rawEvidence.present) {
      map['raw_evidence'] = Variable<String>(rawEvidence.value);
    }
    if (fixCommand.present) {
      map['fix_command'] = Variable<String>(fixCommand.value);
    }
    if (fixNotes.present) {
      map['fix_notes'] = Variable<String>(fixNotes.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FindingsCompanion(')
          ..write('id: $id, ')
          ..write('scanId: $scanId, ')
          ..write('domain: $domain, ')
          ..write('severity: $severity, ')
          ..write('findingKey: $findingKey, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('whyItMatters: $whyItMatters, ')
          ..write('rawEvidence: $rawEvidence, ')
          ..write('fixCommand: $fixCommand, ')
          ..write('fixNotes: $fixNotes, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $RemediationLogTable extends RemediationLog
    with TableInfo<$RemediationLogTable, RemediationLogRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemediationLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _findingIdMeta =
      const VerificationMeta('findingId');
  @override
  late final GeneratedColumn<int> findingId = GeneratedColumn<int>(
      'finding_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES findings (id)'));
  static const VerificationMeta _actionTakenMeta =
      const VerificationMeta('actionTaken');
  @override
  late final GeneratedColumn<String> actionTaken = GeneratedColumn<String>(
      'action_taken', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _stdoutMeta = const VerificationMeta('stdout');
  @override
  late final GeneratedColumn<String> stdout = GeneratedColumn<String>(
      'stdout', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _stderrMeta = const VerificationMeta('stderr');
  @override
  late final GeneratedColumn<String> stderr = GeneratedColumn<String>(
      'stderr', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _exitCodeMeta =
      const VerificationMeta('exitCode');
  @override
  late final GeneratedColumn<int> exitCode = GeneratedColumn<int>(
      'exit_code', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _appliedAtMeta =
      const VerificationMeta('appliedAt');
  @override
  late final GeneratedColumn<DateTime> appliedAt = GeneratedColumn<DateTime>(
      'applied_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _appliedByMeta =
      const VerificationMeta('appliedBy');
  @override
  late final GeneratedColumn<String> appliedBy = GeneratedColumn<String>(
      'applied_by', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        findingId,
        actionTaken,
        stdout,
        stderr,
        exitCode,
        appliedAt,
        appliedBy
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'remediation_log';
  @override
  VerificationContext validateIntegrity(
      Insertable<RemediationLogRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('finding_id')) {
      context.handle(_findingIdMeta,
          findingId.isAcceptableOrUnknown(data['finding_id']!, _findingIdMeta));
    } else if (isInserting) {
      context.missing(_findingIdMeta);
    }
    if (data.containsKey('action_taken')) {
      context.handle(
          _actionTakenMeta,
          actionTaken.isAcceptableOrUnknown(
              data['action_taken']!, _actionTakenMeta));
    } else if (isInserting) {
      context.missing(_actionTakenMeta);
    }
    if (data.containsKey('stdout')) {
      context.handle(_stdoutMeta,
          stdout.isAcceptableOrUnknown(data['stdout']!, _stdoutMeta));
    }
    if (data.containsKey('stderr')) {
      context.handle(_stderrMeta,
          stderr.isAcceptableOrUnknown(data['stderr']!, _stderrMeta));
    }
    if (data.containsKey('exit_code')) {
      context.handle(_exitCodeMeta,
          exitCode.isAcceptableOrUnknown(data['exit_code']!, _exitCodeMeta));
    }
    if (data.containsKey('applied_at')) {
      context.handle(_appliedAtMeta,
          appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta));
    } else if (isInserting) {
      context.missing(_appliedAtMeta);
    }
    if (data.containsKey('applied_by')) {
      context.handle(_appliedByMeta,
          appliedBy.isAcceptableOrUnknown(data['applied_by']!, _appliedByMeta));
    } else if (isInserting) {
      context.missing(_appliedByMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RemediationLogRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RemediationLogRecord(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      findingId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}finding_id'])!,
      actionTaken: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action_taken'])!,
      stdout: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stdout']),
      stderr: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stderr']),
      exitCode: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}exit_code']),
      appliedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}applied_at'])!,
      appliedBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}applied_by'])!,
    );
  }

  @override
  $RemediationLogTable createAlias(String alias) {
    return $RemediationLogTable(attachedDatabase, alias);
  }
}

class RemediationLogRecord extends DataClass
    implements Insertable<RemediationLogRecord> {
  final int id;
  final int findingId;
  final String actionTaken;
  final String? stdout;
  final String? stderr;
  final int? exitCode;
  final DateTime appliedAt;
  final String appliedBy;
  const RemediationLogRecord(
      {required this.id,
      required this.findingId,
      required this.actionTaken,
      this.stdout,
      this.stderr,
      this.exitCode,
      required this.appliedAt,
      required this.appliedBy});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['finding_id'] = Variable<int>(findingId);
    map['action_taken'] = Variable<String>(actionTaken);
    if (!nullToAbsent || stdout != null) {
      map['stdout'] = Variable<String>(stdout);
    }
    if (!nullToAbsent || stderr != null) {
      map['stderr'] = Variable<String>(stderr);
    }
    if (!nullToAbsent || exitCode != null) {
      map['exit_code'] = Variable<int>(exitCode);
    }
    map['applied_at'] = Variable<DateTime>(appliedAt);
    map['applied_by'] = Variable<String>(appliedBy);
    return map;
  }

  RemediationLogCompanion toCompanion(bool nullToAbsent) {
    return RemediationLogCompanion(
      id: Value(id),
      findingId: Value(findingId),
      actionTaken: Value(actionTaken),
      stdout:
          stdout == null && nullToAbsent ? const Value.absent() : Value(stdout),
      stderr:
          stderr == null && nullToAbsent ? const Value.absent() : Value(stderr),
      exitCode: exitCode == null && nullToAbsent
          ? const Value.absent()
          : Value(exitCode),
      appliedAt: Value(appliedAt),
      appliedBy: Value(appliedBy),
    );
  }

  factory RemediationLogRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RemediationLogRecord(
      id: serializer.fromJson<int>(json['id']),
      findingId: serializer.fromJson<int>(json['findingId']),
      actionTaken: serializer.fromJson<String>(json['actionTaken']),
      stdout: serializer.fromJson<String?>(json['stdout']),
      stderr: serializer.fromJson<String?>(json['stderr']),
      exitCode: serializer.fromJson<int?>(json['exitCode']),
      appliedAt: serializer.fromJson<DateTime>(json['appliedAt']),
      appliedBy: serializer.fromJson<String>(json['appliedBy']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'findingId': serializer.toJson<int>(findingId),
      'actionTaken': serializer.toJson<String>(actionTaken),
      'stdout': serializer.toJson<String?>(stdout),
      'stderr': serializer.toJson<String?>(stderr),
      'exitCode': serializer.toJson<int?>(exitCode),
      'appliedAt': serializer.toJson<DateTime>(appliedAt),
      'appliedBy': serializer.toJson<String>(appliedBy),
    };
  }

  RemediationLogRecord copyWith(
          {int? id,
          int? findingId,
          String? actionTaken,
          Value<String?> stdout = const Value.absent(),
          Value<String?> stderr = const Value.absent(),
          Value<int?> exitCode = const Value.absent(),
          DateTime? appliedAt,
          String? appliedBy}) =>
      RemediationLogRecord(
        id: id ?? this.id,
        findingId: findingId ?? this.findingId,
        actionTaken: actionTaken ?? this.actionTaken,
        stdout: stdout.present ? stdout.value : this.stdout,
        stderr: stderr.present ? stderr.value : this.stderr,
        exitCode: exitCode.present ? exitCode.value : this.exitCode,
        appliedAt: appliedAt ?? this.appliedAt,
        appliedBy: appliedBy ?? this.appliedBy,
      );
  RemediationLogRecord copyWithCompanion(RemediationLogCompanion data) {
    return RemediationLogRecord(
      id: data.id.present ? data.id.value : this.id,
      findingId: data.findingId.present ? data.findingId.value : this.findingId,
      actionTaken:
          data.actionTaken.present ? data.actionTaken.value : this.actionTaken,
      stdout: data.stdout.present ? data.stdout.value : this.stdout,
      stderr: data.stderr.present ? data.stderr.value : this.stderr,
      exitCode: data.exitCode.present ? data.exitCode.value : this.exitCode,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
      appliedBy: data.appliedBy.present ? data.appliedBy.value : this.appliedBy,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RemediationLogRecord(')
          ..write('id: $id, ')
          ..write('findingId: $findingId, ')
          ..write('actionTaken: $actionTaken, ')
          ..write('stdout: $stdout, ')
          ..write('stderr: $stderr, ')
          ..write('exitCode: $exitCode, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('appliedBy: $appliedBy')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, findingId, actionTaken, stdout, stderr,
      exitCode, appliedAt, appliedBy);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RemediationLogRecord &&
          other.id == this.id &&
          other.findingId == this.findingId &&
          other.actionTaken == this.actionTaken &&
          other.stdout == this.stdout &&
          other.stderr == this.stderr &&
          other.exitCode == this.exitCode &&
          other.appliedAt == this.appliedAt &&
          other.appliedBy == this.appliedBy);
}

class RemediationLogCompanion extends UpdateCompanion<RemediationLogRecord> {
  final Value<int> id;
  final Value<int> findingId;
  final Value<String> actionTaken;
  final Value<String?> stdout;
  final Value<String?> stderr;
  final Value<int?> exitCode;
  final Value<DateTime> appliedAt;
  final Value<String> appliedBy;
  const RemediationLogCompanion({
    this.id = const Value.absent(),
    this.findingId = const Value.absent(),
    this.actionTaken = const Value.absent(),
    this.stdout = const Value.absent(),
    this.stderr = const Value.absent(),
    this.exitCode = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.appliedBy = const Value.absent(),
  });
  RemediationLogCompanion.insert({
    this.id = const Value.absent(),
    required int findingId,
    required String actionTaken,
    this.stdout = const Value.absent(),
    this.stderr = const Value.absent(),
    this.exitCode = const Value.absent(),
    required DateTime appliedAt,
    required String appliedBy,
  })  : findingId = Value(findingId),
        actionTaken = Value(actionTaken),
        appliedAt = Value(appliedAt),
        appliedBy = Value(appliedBy);
  static Insertable<RemediationLogRecord> custom({
    Expression<int>? id,
    Expression<int>? findingId,
    Expression<String>? actionTaken,
    Expression<String>? stdout,
    Expression<String>? stderr,
    Expression<int>? exitCode,
    Expression<DateTime>? appliedAt,
    Expression<String>? appliedBy,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (findingId != null) 'finding_id': findingId,
      if (actionTaken != null) 'action_taken': actionTaken,
      if (stdout != null) 'stdout': stdout,
      if (stderr != null) 'stderr': stderr,
      if (exitCode != null) 'exit_code': exitCode,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (appliedBy != null) 'applied_by': appliedBy,
    });
  }

  RemediationLogCompanion copyWith(
      {Value<int>? id,
      Value<int>? findingId,
      Value<String>? actionTaken,
      Value<String?>? stdout,
      Value<String?>? stderr,
      Value<int?>? exitCode,
      Value<DateTime>? appliedAt,
      Value<String>? appliedBy}) {
    return RemediationLogCompanion(
      id: id ?? this.id,
      findingId: findingId ?? this.findingId,
      actionTaken: actionTaken ?? this.actionTaken,
      stdout: stdout ?? this.stdout,
      stderr: stderr ?? this.stderr,
      exitCode: exitCode ?? this.exitCode,
      appliedAt: appliedAt ?? this.appliedAt,
      appliedBy: appliedBy ?? this.appliedBy,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (findingId.present) {
      map['finding_id'] = Variable<int>(findingId.value);
    }
    if (actionTaken.present) {
      map['action_taken'] = Variable<String>(actionTaken.value);
    }
    if (stdout.present) {
      map['stdout'] = Variable<String>(stdout.value);
    }
    if (stderr.present) {
      map['stderr'] = Variable<String>(stderr.value);
    }
    if (exitCode.present) {
      map['exit_code'] = Variable<int>(exitCode.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<DateTime>(appliedAt.value);
    }
    if (appliedBy.present) {
      map['applied_by'] = Variable<String>(appliedBy.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemediationLogCompanion(')
          ..write('id: $id, ')
          ..write('findingId: $findingId, ')
          ..write('actionTaken: $actionTaken, ')
          ..write('stdout: $stdout, ')
          ..write('stderr: $stderr, ')
          ..write('exitCode: $exitCode, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('appliedBy: $appliedBy')
          ..write(')'))
        .toString();
  }
}

class $SnapshotsTable extends Snapshots
    with TableInfo<$SnapshotsTable, SnapshotRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _scanIdMeta = const VerificationMeta('scanId');
  @override
  late final GeneratedColumn<int> scanId = GeneratedColumn<int>(
      'scan_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('REFERENCES scans (id)'));
  static const VerificationMeta _domainMeta = const VerificationMeta('domain');
  @override
  late final GeneratedColumn<String> domain = GeneratedColumn<String>(
      'domain', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dataJsonMeta =
      const VerificationMeta('dataJson');
  @override
  late final GeneratedColumn<String> dataJson = GeneratedColumn<String>(
      'data_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _takenAtMeta =
      const VerificationMeta('takenAt');
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
      'taken_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, scanId, domain, dataJson, takenAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'snapshots';
  @override
  VerificationContext validateIntegrity(Insertable<SnapshotRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('scan_id')) {
      context.handle(_scanIdMeta,
          scanId.isAcceptableOrUnknown(data['scan_id']!, _scanIdMeta));
    } else if (isInserting) {
      context.missing(_scanIdMeta);
    }
    if (data.containsKey('domain')) {
      context.handle(_domainMeta,
          domain.isAcceptableOrUnknown(data['domain']!, _domainMeta));
    } else if (isInserting) {
      context.missing(_domainMeta);
    }
    if (data.containsKey('data_json')) {
      context.handle(_dataJsonMeta,
          dataJson.isAcceptableOrUnknown(data['data_json']!, _dataJsonMeta));
    } else if (isInserting) {
      context.missing(_dataJsonMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(_takenAtMeta,
          takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta));
    } else if (isInserting) {
      context.missing(_takenAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SnapshotRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SnapshotRecord(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      scanId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scan_id'])!,
      domain: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}domain'])!,
      dataJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}data_json'])!,
      takenAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}taken_at'])!,
    );
  }

  @override
  $SnapshotsTable createAlias(String alias) {
    return $SnapshotsTable(attachedDatabase, alias);
  }
}

class SnapshotRecord extends DataClass implements Insertable<SnapshotRecord> {
  final int id;
  final int scanId;
  final String domain;
  final String dataJson;
  final DateTime takenAt;
  const SnapshotRecord(
      {required this.id,
      required this.scanId,
      required this.domain,
      required this.dataJson,
      required this.takenAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['scan_id'] = Variable<int>(scanId);
    map['domain'] = Variable<String>(domain);
    map['data_json'] = Variable<String>(dataJson);
    map['taken_at'] = Variable<DateTime>(takenAt);
    return map;
  }

  SnapshotsCompanion toCompanion(bool nullToAbsent) {
    return SnapshotsCompanion(
      id: Value(id),
      scanId: Value(scanId),
      domain: Value(domain),
      dataJson: Value(dataJson),
      takenAt: Value(takenAt),
    );
  }

  factory SnapshotRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SnapshotRecord(
      id: serializer.fromJson<int>(json['id']),
      scanId: serializer.fromJson<int>(json['scanId']),
      domain: serializer.fromJson<String>(json['domain']),
      dataJson: serializer.fromJson<String>(json['dataJson']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'scanId': serializer.toJson<int>(scanId),
      'domain': serializer.toJson<String>(domain),
      'dataJson': serializer.toJson<String>(dataJson),
      'takenAt': serializer.toJson<DateTime>(takenAt),
    };
  }

  SnapshotRecord copyWith(
          {int? id,
          int? scanId,
          String? domain,
          String? dataJson,
          DateTime? takenAt}) =>
      SnapshotRecord(
        id: id ?? this.id,
        scanId: scanId ?? this.scanId,
        domain: domain ?? this.domain,
        dataJson: dataJson ?? this.dataJson,
        takenAt: takenAt ?? this.takenAt,
      );
  SnapshotRecord copyWithCompanion(SnapshotsCompanion data) {
    return SnapshotRecord(
      id: data.id.present ? data.id.value : this.id,
      scanId: data.scanId.present ? data.scanId.value : this.scanId,
      domain: data.domain.present ? data.domain.value : this.domain,
      dataJson: data.dataJson.present ? data.dataJson.value : this.dataJson,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SnapshotRecord(')
          ..write('id: $id, ')
          ..write('scanId: $scanId, ')
          ..write('domain: $domain, ')
          ..write('dataJson: $dataJson, ')
          ..write('takenAt: $takenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, scanId, domain, dataJson, takenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SnapshotRecord &&
          other.id == this.id &&
          other.scanId == this.scanId &&
          other.domain == this.domain &&
          other.dataJson == this.dataJson &&
          other.takenAt == this.takenAt);
}

class SnapshotsCompanion extends UpdateCompanion<SnapshotRecord> {
  final Value<int> id;
  final Value<int> scanId;
  final Value<String> domain;
  final Value<String> dataJson;
  final Value<DateTime> takenAt;
  const SnapshotsCompanion({
    this.id = const Value.absent(),
    this.scanId = const Value.absent(),
    this.domain = const Value.absent(),
    this.dataJson = const Value.absent(),
    this.takenAt = const Value.absent(),
  });
  SnapshotsCompanion.insert({
    this.id = const Value.absent(),
    required int scanId,
    required String domain,
    required String dataJson,
    required DateTime takenAt,
  })  : scanId = Value(scanId),
        domain = Value(domain),
        dataJson = Value(dataJson),
        takenAt = Value(takenAt);
  static Insertable<SnapshotRecord> custom({
    Expression<int>? id,
    Expression<int>? scanId,
    Expression<String>? domain,
    Expression<String>? dataJson,
    Expression<DateTime>? takenAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scanId != null) 'scan_id': scanId,
      if (domain != null) 'domain': domain,
      if (dataJson != null) 'data_json': dataJson,
      if (takenAt != null) 'taken_at': takenAt,
    });
  }

  SnapshotsCompanion copyWith(
      {Value<int>? id,
      Value<int>? scanId,
      Value<String>? domain,
      Value<String>? dataJson,
      Value<DateTime>? takenAt}) {
    return SnapshotsCompanion(
      id: id ?? this.id,
      scanId: scanId ?? this.scanId,
      domain: domain ?? this.domain,
      dataJson: dataJson ?? this.dataJson,
      takenAt: takenAt ?? this.takenAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (scanId.present) {
      map['scan_id'] = Variable<int>(scanId.value);
    }
    if (domain.present) {
      map['domain'] = Variable<String>(domain.value);
    }
    if (dataJson.present) {
      map['data_json'] = Variable<String>(dataJson.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('scanId: $scanId, ')
          ..write('domain: $domain, ')
          ..write('dataJson: $dataJson, ')
          ..write('takenAt: $takenAt')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(Insertable<SettingRecord> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRecord(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRecord extends DataClass implements Insertable<SettingRecord> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const SettingRecord(
      {required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory SettingRecord.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRecord(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SettingRecord copyWith({String? key, String? value, DateTime? updatedAt}) =>
      SettingRecord(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  SettingRecord copyWithCompanion(SettingsCompanion data) {
    return SettingRecord(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRecord(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRecord &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class SettingsCompanion extends UpdateCompanion<SettingRecord> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value),
        updatedAt = Value(updatedAt);
  static Insertable<SettingRecord> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith(
      {Value<String>? key,
      Value<String>? value,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ScansTable scans = $ScansTable(this);
  late final $FindingsTable findings = $FindingsTable(this);
  late final $RemediationLogTable remediationLog = $RemediationLogTable(this);
  late final $SnapshotsTable snapshots = $SnapshotsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [scans, findings, remediationLog, snapshots, settings];
}

typedef $$ScansTableCreateCompanionBuilder = ScansCompanion Function({
  Value<int> id,
  required DateTime startedAt,
  Value<DateTime?> finishedAt,
  Value<int?> score,
  required String hostname,
  Value<String?> osVersion,
  Value<String?> kernel,
  required String triggeredBy,
});
typedef $$ScansTableUpdateCompanionBuilder = ScansCompanion Function({
  Value<int> id,
  Value<DateTime> startedAt,
  Value<DateTime?> finishedAt,
  Value<int?> score,
  Value<String> hostname,
  Value<String?> osVersion,
  Value<String?> kernel,
  Value<String> triggeredBy,
});

final class $$ScansTableReferences
    extends BaseReferences<_$AppDatabase, $ScansTable, ScanRecord> {
  $$ScansTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FindingsTable, List<FindingRecord>>
      _findingsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.findings,
              aliasName: 'scans__id__findings__scan_id');

  $$FindingsTableProcessedTableManager get findingsRefs {
    final manager = $$FindingsTableTableManager($_db, $_db.findings)
        .filter((f) => f.scanId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_findingsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SnapshotsTable, List<SnapshotRecord>>
      _snapshotsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.snapshots,
              aliasName: 'scans__id__snapshots__scan_id');

  $$SnapshotsTableProcessedTableManager get snapshotsRefs {
    final manager = $$SnapshotsTableTableManager($_db, $_db.snapshots)
        .filter((f) => f.scanId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_snapshotsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ScansTableFilterComposer extends Composer<_$AppDatabase, $ScansTable> {
  $$ScansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
      column: $table.finishedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get score => $composableBuilder(
      column: $table.score, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hostname => $composableBuilder(
      column: $table.hostname, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get osVersion => $composableBuilder(
      column: $table.osVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kernel => $composableBuilder(
      column: $table.kernel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get triggeredBy => $composableBuilder(
      column: $table.triggeredBy, builder: (column) => ColumnFilters(column));

  Expression<bool> findingsRefs(
      Expression<bool> Function($$FindingsTableFilterComposer f) f) {
    final $$FindingsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.findings,
        getReferencedColumn: (t) => t.scanId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FindingsTableFilterComposer(
              $db: $db,
              $table: $db.findings,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> snapshotsRefs(
      Expression<bool> Function($$SnapshotsTableFilterComposer f) f) {
    final $$SnapshotsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.snapshots,
        getReferencedColumn: (t) => t.scanId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SnapshotsTableFilterComposer(
              $db: $db,
              $table: $db.snapshots,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ScansTableOrderingComposer
    extends Composer<_$AppDatabase, $ScansTable> {
  $$ScansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
      column: $table.finishedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get score => $composableBuilder(
      column: $table.score, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hostname => $composableBuilder(
      column: $table.hostname, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get osVersion => $composableBuilder(
      column: $table.osVersion, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kernel => $composableBuilder(
      column: $table.kernel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get triggeredBy => $composableBuilder(
      column: $table.triggeredBy, builder: (column) => ColumnOrderings(column));
}

class $$ScansTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScansTable> {
  $$ScansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
      column: $table.finishedAt, builder: (column) => column);

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<String> get hostname =>
      $composableBuilder(column: $table.hostname, builder: (column) => column);

  GeneratedColumn<String> get osVersion =>
      $composableBuilder(column: $table.osVersion, builder: (column) => column);

  GeneratedColumn<String> get kernel =>
      $composableBuilder(column: $table.kernel, builder: (column) => column);

  GeneratedColumn<String> get triggeredBy => $composableBuilder(
      column: $table.triggeredBy, builder: (column) => column);

  Expression<T> findingsRefs<T extends Object>(
      Expression<T> Function($$FindingsTableAnnotationComposer a) f) {
    final $$FindingsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.findings,
        getReferencedColumn: (t) => t.scanId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FindingsTableAnnotationComposer(
              $db: $db,
              $table: $db.findings,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> snapshotsRefs<T extends Object>(
      Expression<T> Function($$SnapshotsTableAnnotationComposer a) f) {
    final $$SnapshotsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.snapshots,
        getReferencedColumn: (t) => t.scanId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$SnapshotsTableAnnotationComposer(
              $db: $db,
              $table: $db.snapshots,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ScansTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ScansTable,
    ScanRecord,
    $$ScansTableFilterComposer,
    $$ScansTableOrderingComposer,
    $$ScansTableAnnotationComposer,
    $$ScansTableCreateCompanionBuilder,
    $$ScansTableUpdateCompanionBuilder,
    (ScanRecord, $$ScansTableReferences),
    ScanRecord,
    PrefetchHooks Function({bool findingsRefs, bool snapshotsRefs})> {
  $$ScansTableTableManager(_$AppDatabase db, $ScansTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<DateTime> startedAt = const Value.absent(),
            Value<DateTime?> finishedAt = const Value.absent(),
            Value<int?> score = const Value.absent(),
            Value<String> hostname = const Value.absent(),
            Value<String?> osVersion = const Value.absent(),
            Value<String?> kernel = const Value.absent(),
            Value<String> triggeredBy = const Value.absent(),
          }) =>
              ScansCompanion(
            id: id,
            startedAt: startedAt,
            finishedAt: finishedAt,
            score: score,
            hostname: hostname,
            osVersion: osVersion,
            kernel: kernel,
            triggeredBy: triggeredBy,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required DateTime startedAt,
            Value<DateTime?> finishedAt = const Value.absent(),
            Value<int?> score = const Value.absent(),
            required String hostname,
            Value<String?> osVersion = const Value.absent(),
            Value<String?> kernel = const Value.absent(),
            required String triggeredBy,
          }) =>
              ScansCompanion.insert(
            id: id,
            startedAt: startedAt,
            finishedAt: finishedAt,
            score: score,
            hostname: hostname,
            osVersion: osVersion,
            kernel: kernel,
            triggeredBy: triggeredBy,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ScansTable, ScanRecord>(table),
                    $$ScansTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {findingsRefs = false, snapshotsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (findingsRefs) db.findings,
                if (snapshotsRefs) db.snapshots
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (findingsRefs)
                    await $_getPrefetchedDataByColumns<ScanRecord, $ScansTable,
                            FindingRecord, $FindingsTable>(
                        currentTable: table,
                        referencedTable:
                            $$ScansTableReferences._findingsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ScansTableReferences(db, table, p0).findingsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'scan_id',
                        typedResults: items),
                  if (snapshotsRefs)
                    await $_getPrefetchedDataByColumns<ScanRecord, $ScansTable,
                            SnapshotRecord, $SnapshotsTable>(
                        currentTable: table,
                        referencedTable:
                            $$ScansTableReferences._snapshotsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ScansTableReferences(db, table, p0).snapshotsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'scan_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$ScansTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ScansTable,
    ScanRecord,
    $$ScansTableFilterComposer,
    $$ScansTableOrderingComposer,
    $$ScansTableAnnotationComposer,
    $$ScansTableCreateCompanionBuilder,
    $$ScansTableUpdateCompanionBuilder,
    (ScanRecord, $$ScansTableReferences),
    ScanRecord,
    PrefetchHooks Function({bool findingsRefs, bool snapshotsRefs})>;
typedef $$FindingsTableCreateCompanionBuilder = FindingsCompanion Function({
  Value<int> id,
  required int scanId,
  required String domain,
  required String severity,
  required String findingKey,
  required String title,
  required String description,
  Value<String?> whyItMatters,
  Value<String?> rawEvidence,
  Value<String?> fixCommand,
  Value<String?> fixNotes,
  Value<String> status,
  required DateTime createdAt,
});
typedef $$FindingsTableUpdateCompanionBuilder = FindingsCompanion Function({
  Value<int> id,
  Value<int> scanId,
  Value<String> domain,
  Value<String> severity,
  Value<String> findingKey,
  Value<String> title,
  Value<String> description,
  Value<String?> whyItMatters,
  Value<String?> rawEvidence,
  Value<String?> fixCommand,
  Value<String?> fixNotes,
  Value<String> status,
  Value<DateTime> createdAt,
});

final class $$FindingsTableReferences
    extends BaseReferences<_$AppDatabase, $FindingsTable, FindingRecord> {
  $$FindingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ScansTable _scanIdTable(_$AppDatabase db) =>
      db.scans.createAlias('findings__scan_id__scans__id');

  $$ScansTableProcessedTableManager get scanId {
    final $_column = $_itemColumn<int>('scan_id')!;

    final manager = $$ScansTableTableManager($_db, $_db.scans)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scanIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$RemediationLogTable, List<RemediationLogRecord>>
      _remediationLogRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.remediationLog,
              aliasName: 'findings__id__remediation_log__finding_id');

  $$RemediationLogTableProcessedTableManager get remediationLogRefs {
    final manager = $$RemediationLogTableTableManager($_db, $_db.remediationLog)
        .filter((f) => f.findingId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_remediationLogRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FindingsTableFilterComposer
    extends Composer<_$AppDatabase, $FindingsTable> {
  $$FindingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get domain => $composableBuilder(
      column: $table.domain, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get severity => $composableBuilder(
      column: $table.severity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get findingKey => $composableBuilder(
      column: $table.findingKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get whyItMatters => $composableBuilder(
      column: $table.whyItMatters, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawEvidence => $composableBuilder(
      column: $table.rawEvidence, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fixCommand => $composableBuilder(
      column: $table.fixCommand, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fixNotes => $composableBuilder(
      column: $table.fixNotes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$ScansTableFilterComposer get scanId {
    final $$ScansTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scanId,
        referencedTable: $db.scans,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ScansTableFilterComposer(
              $db: $db,
              $table: $db.scans,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> remediationLogRefs(
      Expression<bool> Function($$RemediationLogTableFilterComposer f) f) {
    final $$RemediationLogTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.remediationLog,
        getReferencedColumn: (t) => t.findingId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RemediationLogTableFilterComposer(
              $db: $db,
              $table: $db.remediationLog,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FindingsTableOrderingComposer
    extends Composer<_$AppDatabase, $FindingsTable> {
  $$FindingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get domain => $composableBuilder(
      column: $table.domain, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get severity => $composableBuilder(
      column: $table.severity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get findingKey => $composableBuilder(
      column: $table.findingKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get whyItMatters => $composableBuilder(
      column: $table.whyItMatters,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawEvidence => $composableBuilder(
      column: $table.rawEvidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fixCommand => $composableBuilder(
      column: $table.fixCommand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fixNotes => $composableBuilder(
      column: $table.fixNotes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$ScansTableOrderingComposer get scanId {
    final $$ScansTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scanId,
        referencedTable: $db.scans,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ScansTableOrderingComposer(
              $db: $db,
              $table: $db.scans,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$FindingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FindingsTable> {
  $$FindingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get domain =>
      $composableBuilder(column: $table.domain, builder: (column) => column);

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<String> get findingKey => $composableBuilder(
      column: $table.findingKey, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get whyItMatters => $composableBuilder(
      column: $table.whyItMatters, builder: (column) => column);

  GeneratedColumn<String> get rawEvidence => $composableBuilder(
      column: $table.rawEvidence, builder: (column) => column);

  GeneratedColumn<String> get fixCommand => $composableBuilder(
      column: $table.fixCommand, builder: (column) => column);

  GeneratedColumn<String> get fixNotes =>
      $composableBuilder(column: $table.fixNotes, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ScansTableAnnotationComposer get scanId {
    final $$ScansTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scanId,
        referencedTable: $db.scans,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ScansTableAnnotationComposer(
              $db: $db,
              $table: $db.scans,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> remediationLogRefs<T extends Object>(
      Expression<T> Function($$RemediationLogTableAnnotationComposer a) f) {
    final $$RemediationLogTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.remediationLog,
        getReferencedColumn: (t) => t.findingId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RemediationLogTableAnnotationComposer(
              $db: $db,
              $table: $db.remediationLog,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FindingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FindingsTable,
    FindingRecord,
    $$FindingsTableFilterComposer,
    $$FindingsTableOrderingComposer,
    $$FindingsTableAnnotationComposer,
    $$FindingsTableCreateCompanionBuilder,
    $$FindingsTableUpdateCompanionBuilder,
    (FindingRecord, $$FindingsTableReferences),
    FindingRecord,
    PrefetchHooks Function({bool scanId, bool remediationLogRefs})> {
  $$FindingsTableTableManager(_$AppDatabase db, $FindingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FindingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FindingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FindingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> scanId = const Value.absent(),
            Value<String> domain = const Value.absent(),
            Value<String> severity = const Value.absent(),
            Value<String> findingKey = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String?> whyItMatters = const Value.absent(),
            Value<String?> rawEvidence = const Value.absent(),
            Value<String?> fixCommand = const Value.absent(),
            Value<String?> fixNotes = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              FindingsCompanion(
            id: id,
            scanId: scanId,
            domain: domain,
            severity: severity,
            findingKey: findingKey,
            title: title,
            description: description,
            whyItMatters: whyItMatters,
            rawEvidence: rawEvidence,
            fixCommand: fixCommand,
            fixNotes: fixNotes,
            status: status,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int scanId,
            required String domain,
            required String severity,
            required String findingKey,
            required String title,
            required String description,
            Value<String?> whyItMatters = const Value.absent(),
            Value<String?> rawEvidence = const Value.absent(),
            Value<String?> fixCommand = const Value.absent(),
            Value<String?> fixNotes = const Value.absent(),
            Value<String> status = const Value.absent(),
            required DateTime createdAt,
          }) =>
              FindingsCompanion.insert(
            id: id,
            scanId: scanId,
            domain: domain,
            severity: severity,
            findingKey: findingKey,
            title: title,
            description: description,
            whyItMatters: whyItMatters,
            rawEvidence: rawEvidence,
            fixCommand: fixCommand,
            fixNotes: fixNotes,
            status: status,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$FindingsTable, FindingRecord>(table),
                    $$FindingsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {scanId = false, remediationLogRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (remediationLogRefs) db.remediationLog
              ],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (scanId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.scanId,
                    referencedTable: $$FindingsTableReferences._scanIdTable(db),
                    referencedColumn:
                        $$FindingsTableReferences._scanIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (remediationLogRefs)
                    await $_getPrefetchedDataByColumns<
                            FindingRecord,
                            $FindingsTable,
                            RemediationLogRecord,
                            $RemediationLogTable>(
                        currentTable: table,
                        referencedTable: $$FindingsTableReferences
                            ._remediationLogRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$FindingsTableReferences(db, table, p0)
                                .remediationLogRefs,
                        currentColumn: 'id',
                        referencedColumn: 'finding_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$FindingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FindingsTable,
    FindingRecord,
    $$FindingsTableFilterComposer,
    $$FindingsTableOrderingComposer,
    $$FindingsTableAnnotationComposer,
    $$FindingsTableCreateCompanionBuilder,
    $$FindingsTableUpdateCompanionBuilder,
    (FindingRecord, $$FindingsTableReferences),
    FindingRecord,
    PrefetchHooks Function({bool scanId, bool remediationLogRefs})>;
typedef $$RemediationLogTableCreateCompanionBuilder = RemediationLogCompanion
    Function({
  Value<int> id,
  required int findingId,
  required String actionTaken,
  Value<String?> stdout,
  Value<String?> stderr,
  Value<int?> exitCode,
  required DateTime appliedAt,
  required String appliedBy,
});
typedef $$RemediationLogTableUpdateCompanionBuilder = RemediationLogCompanion
    Function({
  Value<int> id,
  Value<int> findingId,
  Value<String> actionTaken,
  Value<String?> stdout,
  Value<String?> stderr,
  Value<int?> exitCode,
  Value<DateTime> appliedAt,
  Value<String> appliedBy,
});

final class $$RemediationLogTableReferences extends BaseReferences<
    _$AppDatabase, $RemediationLogTable, RemediationLogRecord> {
  $$RemediationLogTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $FindingsTable _findingIdTable(_$AppDatabase db) =>
      db.findings.createAlias('remediation_log__finding_id__findings__id');

  $$FindingsTableProcessedTableManager get findingId {
    final $_column = $_itemColumn<int>('finding_id')!;

    final manager = $$FindingsTableTableManager($_db, $_db.findings)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_findingIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$RemediationLogTableFilterComposer
    extends Composer<_$AppDatabase, $RemediationLogTable> {
  $$RemediationLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actionTaken => $composableBuilder(
      column: $table.actionTaken, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stdout => $composableBuilder(
      column: $table.stdout, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stderr => $composableBuilder(
      column: $table.stderr, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get exitCode => $composableBuilder(
      column: $table.exitCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get appliedAt => $composableBuilder(
      column: $table.appliedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get appliedBy => $composableBuilder(
      column: $table.appliedBy, builder: (column) => ColumnFilters(column));

  $$FindingsTableFilterComposer get findingId {
    final $$FindingsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.findingId,
        referencedTable: $db.findings,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FindingsTableFilterComposer(
              $db: $db,
              $table: $db.findings,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RemediationLogTableOrderingComposer
    extends Composer<_$AppDatabase, $RemediationLogTable> {
  $$RemediationLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actionTaken => $composableBuilder(
      column: $table.actionTaken, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stdout => $composableBuilder(
      column: $table.stdout, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stderr => $composableBuilder(
      column: $table.stderr, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get exitCode => $composableBuilder(
      column: $table.exitCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get appliedAt => $composableBuilder(
      column: $table.appliedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appliedBy => $composableBuilder(
      column: $table.appliedBy, builder: (column) => ColumnOrderings(column));

  $$FindingsTableOrderingComposer get findingId {
    final $$FindingsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.findingId,
        referencedTable: $db.findings,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FindingsTableOrderingComposer(
              $db: $db,
              $table: $db.findings,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RemediationLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemediationLogTable> {
  $$RemediationLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get actionTaken => $composableBuilder(
      column: $table.actionTaken, builder: (column) => column);

  GeneratedColumn<String> get stdout =>
      $composableBuilder(column: $table.stdout, builder: (column) => column);

  GeneratedColumn<String> get stderr =>
      $composableBuilder(column: $table.stderr, builder: (column) => column);

  GeneratedColumn<int> get exitCode =>
      $composableBuilder(column: $table.exitCode, builder: (column) => column);

  GeneratedColumn<DateTime> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => column);

  GeneratedColumn<String> get appliedBy =>
      $composableBuilder(column: $table.appliedBy, builder: (column) => column);

  $$FindingsTableAnnotationComposer get findingId {
    final $$FindingsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.findingId,
        referencedTable: $db.findings,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FindingsTableAnnotationComposer(
              $db: $db,
              $table: $db.findings,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RemediationLogTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RemediationLogTable,
    RemediationLogRecord,
    $$RemediationLogTableFilterComposer,
    $$RemediationLogTableOrderingComposer,
    $$RemediationLogTableAnnotationComposer,
    $$RemediationLogTableCreateCompanionBuilder,
    $$RemediationLogTableUpdateCompanionBuilder,
    (RemediationLogRecord, $$RemediationLogTableReferences),
    RemediationLogRecord,
    PrefetchHooks Function({bool findingId})> {
  $$RemediationLogTableTableManager(
      _$AppDatabase db, $RemediationLogTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemediationLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemediationLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemediationLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> findingId = const Value.absent(),
            Value<String> actionTaken = const Value.absent(),
            Value<String?> stdout = const Value.absent(),
            Value<String?> stderr = const Value.absent(),
            Value<int?> exitCode = const Value.absent(),
            Value<DateTime> appliedAt = const Value.absent(),
            Value<String> appliedBy = const Value.absent(),
          }) =>
              RemediationLogCompanion(
            id: id,
            findingId: findingId,
            actionTaken: actionTaken,
            stdout: stdout,
            stderr: stderr,
            exitCode: exitCode,
            appliedAt: appliedAt,
            appliedBy: appliedBy,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int findingId,
            required String actionTaken,
            Value<String?> stdout = const Value.absent(),
            Value<String?> stderr = const Value.absent(),
            Value<int?> exitCode = const Value.absent(),
            required DateTime appliedAt,
            required String appliedBy,
          }) =>
              RemediationLogCompanion.insert(
            id: id,
            findingId: findingId,
            actionTaken: actionTaken,
            stdout: stdout,
            stderr: stderr,
            exitCode: exitCode,
            appliedAt: appliedAt,
            appliedBy: appliedBy,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$RemediationLogTable, RemediationLogRecord>(
                        table),
                    $$RemediationLogTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({findingId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (findingId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.findingId,
                    referencedTable:
                        $$RemediationLogTableReferences._findingIdTable(db),
                    referencedColumn:
                        $$RemediationLogTableReferences._findingIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$RemediationLogTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RemediationLogTable,
    RemediationLogRecord,
    $$RemediationLogTableFilterComposer,
    $$RemediationLogTableOrderingComposer,
    $$RemediationLogTableAnnotationComposer,
    $$RemediationLogTableCreateCompanionBuilder,
    $$RemediationLogTableUpdateCompanionBuilder,
    (RemediationLogRecord, $$RemediationLogTableReferences),
    RemediationLogRecord,
    PrefetchHooks Function({bool findingId})>;
typedef $$SnapshotsTableCreateCompanionBuilder = SnapshotsCompanion Function({
  Value<int> id,
  required int scanId,
  required String domain,
  required String dataJson,
  required DateTime takenAt,
});
typedef $$SnapshotsTableUpdateCompanionBuilder = SnapshotsCompanion Function({
  Value<int> id,
  Value<int> scanId,
  Value<String> domain,
  Value<String> dataJson,
  Value<DateTime> takenAt,
});

final class $$SnapshotsTableReferences
    extends BaseReferences<_$AppDatabase, $SnapshotsTable, SnapshotRecord> {
  $$SnapshotsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ScansTable _scanIdTable(_$AppDatabase db) =>
      db.scans.createAlias('snapshots__scan_id__scans__id');

  $$ScansTableProcessedTableManager get scanId {
    final $_column = $_itemColumn<int>('scan_id')!;

    final manager = $$ScansTableTableManager($_db, $_db.scans)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scanIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $SnapshotsTable> {
  $$SnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get domain => $composableBuilder(
      column: $table.domain, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dataJson => $composableBuilder(
      column: $table.dataJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnFilters(column));

  $$ScansTableFilterComposer get scanId {
    final $$ScansTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scanId,
        referencedTable: $db.scans,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ScansTableFilterComposer(
              $db: $db,
              $table: $db.scans,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $SnapshotsTable> {
  $$SnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get domain => $composableBuilder(
      column: $table.domain, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dataJson => $composableBuilder(
      column: $table.dataJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
      column: $table.takenAt, builder: (column) => ColumnOrderings(column));

  $$ScansTableOrderingComposer get scanId {
    final $$ScansTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scanId,
        referencedTable: $db.scans,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ScansTableOrderingComposer(
              $db: $db,
              $table: $db.scans,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SnapshotsTable> {
  $$SnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get domain =>
      $composableBuilder(column: $table.domain, builder: (column) => column);

  GeneratedColumn<String> get dataJson =>
      $composableBuilder(column: $table.dataJson, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  $$ScansTableAnnotationComposer get scanId {
    final $$ScansTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.scanId,
        referencedTable: $db.scans,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ScansTableAnnotationComposer(
              $db: $db,
              $table: $db.scans,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$SnapshotsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SnapshotsTable,
    SnapshotRecord,
    $$SnapshotsTableFilterComposer,
    $$SnapshotsTableOrderingComposer,
    $$SnapshotsTableAnnotationComposer,
    $$SnapshotsTableCreateCompanionBuilder,
    $$SnapshotsTableUpdateCompanionBuilder,
    (SnapshotRecord, $$SnapshotsTableReferences),
    SnapshotRecord,
    PrefetchHooks Function({bool scanId})> {
  $$SnapshotsTableTableManager(_$AppDatabase db, $SnapshotsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> scanId = const Value.absent(),
            Value<String> domain = const Value.absent(),
            Value<String> dataJson = const Value.absent(),
            Value<DateTime> takenAt = const Value.absent(),
          }) =>
              SnapshotsCompanion(
            id: id,
            scanId: scanId,
            domain: domain,
            dataJson: dataJson,
            takenAt: takenAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int scanId,
            required String domain,
            required String dataJson,
            required DateTime takenAt,
          }) =>
              SnapshotsCompanion.insert(
            id: id,
            scanId: scanId,
            domain: domain,
            dataJson: dataJson,
            takenAt: takenAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SnapshotsTable, SnapshotRecord>(table),
                    $$SnapshotsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({scanId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (scanId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.scanId,
                    referencedTable:
                        $$SnapshotsTableReferences._scanIdTable(db),
                    referencedColumn:
                        $$SnapshotsTableReferences._scanIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$SnapshotsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SnapshotsTable,
    SnapshotRecord,
    $$SnapshotsTableFilterComposer,
    $$SnapshotsTableOrderingComposer,
    $$SnapshotsTableAnnotationComposer,
    $$SnapshotsTableCreateCompanionBuilder,
    $$SnapshotsTableUpdateCompanionBuilder,
    (SnapshotRecord, $$SnapshotsTableReferences),
    SnapshotRecord,
    PrefetchHooks Function({bool scanId})>;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SettingsTable,
    SettingRecord,
    $$SettingsTableFilterComposer,
    $$SettingsTableOrderingComposer,
    $$SettingsTableAnnotationComposer,
    $$SettingsTableCreateCompanionBuilder,
    $$SettingsTableUpdateCompanionBuilder,
    (
      SettingRecord,
      BaseReferences<_$AppDatabase, $SettingsTable, SettingRecord>
    ),
    SettingRecord,
    PrefetchHooks Function()> {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SettingsCompanion(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              SettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SettingsTable, SettingRecord>(table),
                    BaseReferences<_$AppDatabase, $SettingsTable,
                        SettingRecord>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SettingsTable,
    SettingRecord,
    $$SettingsTableFilterComposer,
    $$SettingsTableOrderingComposer,
    $$SettingsTableAnnotationComposer,
    $$SettingsTableCreateCompanionBuilder,
    $$SettingsTableUpdateCompanionBuilder,
    (
      SettingRecord,
      BaseReferences<_$AppDatabase, $SettingsTable, SettingRecord>
    ),
    SettingRecord,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ScansTableTableManager get scans =>
      $$ScansTableTableManager(_db, _db.scans);
  $$FindingsTableTableManager get findings =>
      $$FindingsTableTableManager(_db, _db.findings);
  $$RemediationLogTableTableManager get remediationLog =>
      $$RemediationLogTableTableManager(_db, _db.remediationLog);
  $$SnapshotsTableTableManager get snapshots =>
      $$SnapshotsTableTableManager(_db, _db.snapshots);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
