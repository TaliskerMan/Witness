import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/helpers/process_runner.dart';
import 'package:witness/modules/scan_module.dart';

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
        final result = await ProcessRunner.runPrivileged(
            'ssh-keygen', ['-l', '-f', hostKeyFile.path]);
        if (result.exitCode == 0) {
          final output = result.stdout.trim();
          // Output format typically: "2048 SHA256:.... root@hostname (RSA)"
          final parts = output.split(RegExp(r'\s+'));
          if (parts.isNotEmpty) {
            final bitLength = int.tryParse(parts[0]);
            if (bitLength != null && bitLength < 3072) {
              findings.add(
                Finding(
                  domain: domain,
                  severity: 'medium',
                  findingKey: 'crypto_ssh_rsa_weak',
                  title: 'Weak SSH RSA Host Key',
                  description:
                      'The SSH RSA host key is $bitLength bits long. Modern standards recommend at least 3072 bits.',
                  whyItMatters:
                      'Shorter key lengths are increasingly vulnerable to cryptographic attacks as computing power increases.',
                  rawEvidence: output,
                  // Intentionally NOT a one-click fix. Regenerating the host key
                  // changes the server's identity: every existing client gets a
                  // "REMOTE HOST IDENTIFICATION HAS CHANGED" / possible-MITM error
                  // and must clear known_hosts, and an admin connected over SSH can
                  // be locked out. This is advisory-only with manual steps.
                  fixNotes:
                      'Manual action recommended — this is deliberately NOT automated. '
                      "Regenerating the SSH host key changes the server's identity, so EVERY existing client "
                      'will see a "REMOTE HOST IDENTIFICATION HAS CHANGED" warning and must remove the old key '
                      'from their ~/.ssh/known_hosts before reconnecting. If you are connected over SSH, you may '
                      'be disconnected. When you are ready, on the server run:\n\n'
                      '  sudo rm /etc/ssh/ssh_host_rsa_key /etc/ssh/ssh_host_rsa_key.pub\n'
                      '  sudo ssh-keygen -t rsa -b 4096 -f /etc/ssh/ssh_host_rsa_key -N ""\n'
                      '  sudo systemctl restart ssh\n\n'
                      'Then notify your users so they can re-trust the new key.',
                  createdAt: now,
                ),
              );
            }
          }
        } else {
          findings.add(
            Finding(
              domain: domain,
              severity: 'info',
              findingKey: 'crypto_ssh_keygen_failed',
              title: 'Failed to inspect SSH host key',
              description: 'ssh-keygen returned an error.',
              whyItMatters:
                  'Cannot verify cryptographic strength of the SSH host key.',
              rawEvidence: result.stderr,
              createdAt: now,
            ),
          );
        }
      } catch (error) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'info',
            findingKey: 'crypto_check_error',
            title: 'Crypto check failed',
            description: 'Failed to run ssh-keygen: $error',
            whyItMatters: 'Cannot verify cryptographic strength.',
            createdAt: now,
          ),
        );
      }
    } else {
      // RSA key doesn't exist. That's fine if they are using Ed25519 exclusively.
      // We could add an informational finding, but it's optional.
    }

    // Additional checks (like checking if Ed25519 exists) could be added here later.

    return findings;
  }
}
