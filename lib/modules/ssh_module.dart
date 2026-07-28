import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that audits OpenSSH daemon configuration settings.
class SshModule extends ScanModule {
  @override
  String get domain => 'SSH';

  @override
  String get displayName => 'OpenSSH Daemon';

  @override
  bool get requiresPrivilege => true;

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    const sshConfigPath = '/etc/ssh/sshd_config';

    final configFile = File(sshConfigPath);
    if (!await configFile.exists()) {
      return findings;
    }

    try {
      final lines = await configFile.readAsLines();

      var rootLoginDisabled = false;
      var passwordAuthDisabled = false;
      var emptyPermitDisabled = false;

      // Extremely simple parsing. In reality, we'd need to handle Include directives,
      // Match blocks, and whitespace more robustly.
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.startsWith('#')) continue;

        final parts = trimmed.split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          final key = parts[0].toLowerCase();
          final val = parts[1].toLowerCase();

          if (key == 'permitrootlogin' && val == 'no') {
            rootLoginDisabled = true;
          }
          if (key == 'passwordauthentication' && val == 'no') {
            passwordAuthDisabled = true;
          }
          if (key == 'permitemptypasswords' && val == 'no') {
            emptyPermitDisabled = true;
          }
        }
      }

      final now = DateTime.now();

      if (!rootLoginDisabled) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'high',
            findingKey: 'ssh_permit_root_login',
            title: 'Root Login is permitted over SSH',
            description:
                'The SSH daemon is currently configured to allow direct root logins.',
            whyItMatters:
                'Allowing direct root login increases the risk of brute-force attacks succeeding against the most privileged account on the system.',
            rawEvidence:
                'PermitRootLogin is not explicitly set to "no" in $sshConfigPath',
            // fixCommand MUST be a static literal (executed as root) — inline the
            // path rather than interpolating, even though sshConfigPath is const.
            fixCommand:
                'sed -i -E "s/^#?PermitRootLogin.*/PermitRootLogin no/" /etc/ssh/sshd_config && systemctl restart sshd',
            fixNotes:
                'This will modify $sshConfigPath directly and restart the SSH service. Ensure you have another way to access the machine (e.g. standard user with sudo).',
            createdAt: now,
          ),
        );
      }

      if (!passwordAuthDisabled) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'medium',
            findingKey: 'ssh_password_auth',
            title: 'Password Authentication is enabled',
            description:
                'The SSH daemon allows users to authenticate using passwords instead of key-based authentication.',
            whyItMatters:
                'Passwords are much easier to brute-force or leak than cryptographic keys.',
            rawEvidence:
                'PasswordAuthentication is not explicitly set to "no" in $sshConfigPath',
            fixCommand:
                'sed -i -E "s/^#?PasswordAuthentication.*/PasswordAuthentication no/" /etc/ssh/sshd_config && systemctl restart sshd',
            fixNotes:
                'Ensure you have set up SSH keys for your user before applying this fix, or you will be locked out.',
            createdAt: now,
          ),
        );
      }

      if (!emptyPermitDisabled) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'high',
            findingKey: 'ssh_empty_passwords',
            title: 'Empty Passwords might be permitted',
            description:
                'The SSH daemon is not explicitly configured to reject empty passwords.',
            whyItMatters:
                'Accounts without passwords could be accessed remotely if this is enabled.',
            rawEvidence:
                'PermitEmptyPasswords is not explicitly set to "no" in $sshConfigPath',
            fixCommand:
                'sed -i -E "s/^#?PermitEmptyPasswords.*/PermitEmptyPasswords no/" /etc/ssh/sshd_config && systemctl restart sshd',
            fixNotes: 'This is generally safe to apply.',
            createdAt: now,
          ),
        );
      }
    } catch (error) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'info',
          findingKey: 'ssh_read_error',
          title: 'Could not read SSH config',
          description: 'Encountered an error reading $sshConfigPath: $error',
          whyItMatters:
              'Cannot assess SSH security without reading the configuration file.',
          createdAt: DateTime.now(),
        ),
      );
    }

    return findings;
  }
}
