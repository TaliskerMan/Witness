import 'dart:io';

import '../core/models/finding.dart';
import '../helpers/process_runner.dart';
import 'scan_module.dart';

/// Scan module that audits system cryptographic security, specifically host SSH key bit length.
class CryptoModule extends ScanModule {
  @override
  String get domain => 'Crypto';

  @override
  String get displayName => 'Cryptographic Health';

  @override
  bool get requiresPrivilege => true;

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    // Check SSH RSA Host Key bit length
    final hostKeyFile = File('/etc/ssh/ssh_host_rsa_key');
    if (await hostKeyFile.exists()) {
      try {
        final result = await ProcessRunner.runPrivileged('ssh-keygen', ['-l', '-f', hostKeyFile.path]);
        if (result.exitCode == 0) {
          final output = result.stdout.toString().trim();
          // Output format typically: "2048 SHA256:.... root@hostname (RSA)"
          final parts = output.split(RegExp(r'\s+'));
          if (parts.isNotEmpty) {
            final bitLength = int.tryParse(parts[0]);
            if (bitLength != null && bitLength < 3072) {
              findings.add(Finding(
                domain: domain,
                severity: 'medium',
                findingKey: 'crypto_ssh_rsa_weak',
                title: 'Weak SSH RSA Host Key',
                description: 'The SSH RSA host key is $bitLength bits long. Modern standards recommend at least 3072 bits.',
                whyItMatters: 'Shorter key lengths are increasingly vulnerable to cryptographic attacks as computing power increases.',
                rawEvidence: output,
                fixCommand: 'rm -f /etc/ssh/ssh_host_rsa_key /etc/ssh/ssh_host_rsa_key.pub && ssh-keygen -t rsa -b 4096 -f /etc/ssh/ssh_host_rsa_key -N "" && systemctl restart sshd',
                fixNotes: 'WARNING: Regenerating the host key will cause connecting clients to see a "REMOTE HOST IDENTIFICATION HAS CHANGED" (strict host key checking) error. They will need to remove the old key from their known_hosts file before reconnecting.',
                createdAt: now,
              ));
            }
          }
        } else {
           findings.add(Finding(
            domain: domain,
            severity: 'info',
            findingKey: 'crypto_ssh_keygen_failed',
            title: 'Failed to inspect SSH host key',
            description: 'ssh-keygen returned an error.',
            whyItMatters: 'Cannot verify cryptographic strength of the SSH host key.',
            rawEvidence: result.stderr.toString(),
            createdAt: now,
          ));
        }
      } catch (e) {
         findings.add(Finding(
          domain: domain,
          severity: 'info',
          findingKey: 'crypto_check_error',
          title: 'Crypto check failed',
          description: 'Failed to run ssh-keygen: $e',
          whyItMatters: 'Cannot verify cryptographic strength.',
          createdAt: now,
        ));
      }
    } else {
      // RSA key doesn't exist. That's fine if they are using Ed25519 exclusively.
      // We could add an informational finding, but it's optional.
    }

    // Additional checks (like checking if Ed25519 exists) could be added here later.

    return findings;
  }
}
