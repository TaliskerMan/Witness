import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/apparmor_module.dart';
import 'package:witness/modules/crypto_module.dart';
import 'package:witness/modules/fail2ban_module.dart';
import 'package:witness/modules/file_permissions_module.dart';
import 'package:witness/modules/packages_module.dart';
import 'package:witness/modules/scan_module.dart';
import 'package:witness/modules/ssh_module.dart';
import 'package:witness/modules/sysctl_module.dart';
import 'package:witness/modules/ufw_module.dart';

/// The execution engine that registers and runs all system security audit modules.
class ScanEngine {
  final List<ScanModule> _modules = [
    SshModule(),
    UfwModule(),
    SysctlModule(),
    Fail2banModule(),
    FilePermissionsModule(),
    PackagesModule(),
    ApparmorModule(),
    CryptoModule(),
  ];

  /// Runs all registered scan modules sequentially and aggregates their findings.
  Future<List<Finding>> runAllScans() async {
    final allFindings = <Finding>[];

    // Future expansion: run these in parallel. For now, sequential is fine.
    for (final module in _modules) {
      final findings = await module.run();
      allFindings.addAll(findings);
    }

    return allFindings;
  }
}
