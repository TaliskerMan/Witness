import '../../modules/scan_module.dart';
import '../models/finding.dart';
import '../../modules/ssh_module.dart';
import '../../modules/ufw_module.dart';
import '../../modules/sysctl_module.dart';
import '../../modules/fail2ban_module.dart';
import '../../modules/file_permissions_module.dart';
import '../../modules/packages_module.dart';
import '../../modules/apparmor_module.dart';
import '../../modules/crypto_module.dart';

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
    final List<Finding> allFindings = [];
    
    // Future expansion: run these in parallel. For now, sequential is fine.
    for (var module in _modules) {
      final findings = await module.run();
      allFindings.addAll(findings);
    }
    
    return allFindings;
  }
}
