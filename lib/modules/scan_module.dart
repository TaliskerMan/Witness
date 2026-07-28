import 'package:witness/core/models/finding.dart';

/// Base class defining the contract for all security auditing scan modules.
abstract class ScanModule {
  /// Short identifier matching the domain column in findings table.
  String get domain;

  /// Human-readable display name for the UI.
  String get displayName;

  /// Whether this module requires elevated privileges to run.
  bool get requiresPrivilege => false;

  /// Run all checks in this domain and return findings.
  Future<List<Finding>> run();
}
