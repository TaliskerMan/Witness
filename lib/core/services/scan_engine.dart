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
