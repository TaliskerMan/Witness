import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that displays informational safety notices regarding AppArmor usage.
class ApparmorModule extends ScanModule {
  @override
  String get domain => 'AppArmor';

  @override
  String get displayName => 'Mandatory Access Control';

  @override
  bool get requiresPrivilege => false;

  @override
  Future<List<Finding>> run() async {
    final now = DateTime.now();

    return [
      Finding(
        domain: domain,
        severity: 'info',
        findingKey: 'apparmor_caution',
        title: 'AppArmor Usage Caution',
        description:
            'AppArmor review and alteration has been removed from Witness. '
            'Modifying AppArmor settings is highly dangerous and placing '
            'everything in complain mode can cause significant issues for users.',
        whyItMatters:
            'AppArmor is an advanced topic that can break system functionality '
            'if not handled correctly. Users should not tamper with AppArmor unless '
            'they are completely aware of the potential consequences and accept the risk. '
            'Witness adopts a "first, do no harm" policy here.',
        rawEvidence: 'AppArmor scanning disabled by design.',
        fixNotes:
            'Do not alter AppArmor settings manually unless you are an advanced user '
            'and accept the associated risks.',
        createdAt: now,
      ),
    ];
  }
}
