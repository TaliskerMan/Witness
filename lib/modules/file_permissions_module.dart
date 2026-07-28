import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that audits file permissions and ownership on critical system files (/etc/shadow, /etc/passwd).
class FilePermissionsModule extends ScanModule {
  @override
  String get domain => 'File Perms';

  @override
  String get displayName => 'Critical File Permissions';

  @override
  bool get requiresPrivilege => true;

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    // Check /etc/shadow
    final shadowFile = File('/etc/shadow');
    if (await shadowFile.exists()) {
      final stat = await shadowFile.stat();
      // mode & 0x1FF gets the lower 9 bits (rwxrwxrwx)
      final modeStr = (stat.mode & 0x1FF).toRadixString(8).padLeft(3, '0');

      // Expected on Ubuntu/Pop!_OS is usually 640 (root:shadow) or 600 (root:root)
      if (modeStr != '640' && modeStr != '600' && modeStr != '000') {
        findings.add(
          Finding(
            domain: domain,
            severity: 'critical',
            findingKey: 'perms_etc_shadow',
            title: '/etc/shadow permissions are too loose',
            description:
                'The /etc/shadow file has permissions $modeStr, which is insecure.',
            whyItMatters:
                'The /etc/shadow file contains password hashes. If readable by non-root users, attackers can crack passwords offline.',
            rawEvidence: 'Permissions are $modeStr (expected 640 or 600)',
            fixCommand:
                'chmod 640 /etc/shadow && chown root:shadow /etc/shadow',
            fixNotes:
                'This sets the permissions to 640 and ownership to root:shadow, which is standard for Debian-based systems.',
            createdAt: now,
          ),
        );
      }
    } else {
      findings.add(
        Finding(
          domain: domain,
          severity: 'info',
          findingKey: 'perms_no_shadow',
          title: '/etc/shadow not found',
          description: 'The file /etc/shadow does not exist on this system.',
          whyItMatters:
              'Standard Linux systems use this file to store password hashes.',
          createdAt: now,
        ),
      );
    }

    // Check /etc/passwd
    final passwdFile = File('/etc/passwd');
    if (await passwdFile.exists()) {
      final stat = await passwdFile.stat();
      final modeStr = (stat.mode & 0x1FF).toRadixString(8).padLeft(3, '0');

      // Expected is usually 644
      if (modeStr != '644') {
        findings.add(
          Finding(
            domain: domain,
            severity: 'medium',
            findingKey: 'perms_etc_passwd',
            title: '/etc/passwd permissions are incorrect',
            description:
                'The /etc/passwd file has permissions $modeStr, expected 644.',
            whyItMatters:
                'The /etc/passwd file maps usernames to user IDs. If writable by non-root, attackers can create root-equivalent accounts.',
            rawEvidence: 'Permissions are $modeStr (expected 644)',
            fixCommand: 'chmod 644 /etc/passwd && chown root:root /etc/passwd',
            fixNotes:
                'This sets the permissions to 644 and ownership to root:root.',
            createdAt: now,
          ),
        );
      }
    } else {
      findings.add(
        Finding(
          domain: domain,
          severity: 'info',
          findingKey: 'perms_no_passwd',
          title: '/etc/passwd not found',
          description: 'The file /etc/passwd does not exist on this system.',
          whyItMatters:
              'Standard Linux systems use this file for user account information.',
          createdAt: now,
        ),
      );
    }

    return findings;
  }
}
