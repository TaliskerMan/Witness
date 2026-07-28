import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that audits Fail2Ban installation status and SSH jail configurations.
class Fail2banModule extends ScanModule {
  @override
  String get domain => 'Fail2Ban';

  @override
  String get displayName => 'Fail2Ban Intrusion Prevention';

  @override
  bool get requiresPrivilege => true;

  int _parseTime(String timeStr) {
    if (int.tryParse(timeStr) != null) {
      return int.parse(timeStr);
    }

    var totalSeconds = 0;
    final regex = RegExp(r'(\d+)([smhdwy])');
    final matches = regex.allMatches(timeStr);

    for (final match in matches) {
      final value = int.parse(match.group(1)!);
      final unit = match.group(2)!;
      switch (unit) {
        case 's':
          totalSeconds += value;
        case 'm':
          totalSeconds += value * 60;
        case 'h':
          totalSeconds += value * 3600;
        case 'd':
          totalSeconds += value * 86400;
        case 'w':
          totalSeconds += value * 604800;
        case 'y':
          totalSeconds += value * 31536000;
      }
    }
    return totalSeconds;
  }

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    final f2bBinary = File('/usr/bin/fail2ban-client');
    if (!await f2bBinary.exists()) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'high',
          findingKey: 'fail2ban_not_installed',
          title: 'Fail2Ban is not installed',
          description: 'Fail2Ban is not installed on this system.',
          whyItMatters:
              'Fail2Ban protects your system against brute-force attacks by banning IP addresses that show malicious signs.',
          rawEvidence: 'Binary /usr/bin/fail2ban-client not found',
          fixCommand:
              'apt-get install -y fail2ban && systemctl enable --now fail2ban',
          fixNotes:
              'This will install Fail2Ban and start the service with default configurations.',
          createdAt: now,
        ),
      );
      return findings;
    }

    try {
      // fail2ban-client -d parses configuration files without needing root daemon access
      final result = await Process.run('fail2ban-client', ['-d']);
      if (result.exitCode != 0) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'info',
            findingKey: 'fail2ban_config_error',
            title: 'Could not parse Fail2Ban config',
            description: 'fail2ban-client returned a non-zero exit code.',
            whyItMatters: 'Cannot verify jail configurations.',
            rawEvidence: result.stderr.toString(),
            createdAt: now,
          ),
        );
        return findings;
      }

      final output = result.stdout.toString();

      // Parse maxretry
      final maxRetryMatch =
          RegExp(r"\['set',\s*'sshd',\s*'maxretry',\s*(\d+)\]")
              .firstMatch(output);
      int? maxRetry;
      if (maxRetryMatch != null) {
        maxRetry = int.parse(maxRetryMatch.group(1)!);
      }

      // Parse bantime
      final banTimeMatch =
          RegExp(r"\['set',\s*'sshd',\s*'bantime',\s*(?:'([^']+)'|(\d+))\]")
              .firstMatch(output);
      int? banTimeSeconds;
      if (banTimeMatch != null) {
        final banTimeStr = banTimeMatch.group(1) ?? banTimeMatch.group(2);
        if (banTimeStr != null) {
          banTimeSeconds = _parseTime(banTimeStr);
        }
      }

      // We want maxretry <= 3
      if (maxRetry == null || maxRetry > 3) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'medium',
            findingKey: 'fail2ban_sshd_maxretry',
            title: 'SSHD maxretry is too high or not set',
            description:
                'The fail2ban sshd jail permits more than 3 failed login attempts before banning.',
            whyItMatters:
                'Allowing many failed attempts gives attackers more chances to brute-force passwords.',
            rawEvidence: maxRetry != null
                ? 'maxretry = $maxRetry'
                : 'maxretry not found in parsed config',
            fixCommand:
                r'mkdir -p /etc/fail2ban/jail.d && printf "[sshd]\nenabled = true\nmaxretry = 3\n" > /etc/fail2ban/jail.d/witness-sshd-maxretry.conf && systemctl restart fail2ban',
            fixNotes:
                'Writes a dedicated, idempotent drop-in (jail.d/witness-sshd-maxretry.conf) rather than editing the shared jail.local in place, so re-applying is always safe and your existing config is untouched.',
            createdAt: now,
          ),
        );
      }

      // We want bantime >= 3600 (1 hour)
      if (banTimeSeconds == null || banTimeSeconds < 3600) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'medium',
            findingKey: 'fail2ban_sshd_bantime',
            title: 'SSHD bantime is too short or not set',
            description:
                'The fail2ban sshd jail bans attackers for less than 1 hour (3600 seconds).',
            whyItMatters:
                'Short ban times allow attackers to resume brute-forcing relatively quickly.',
            rawEvidence: banTimeSeconds != null
                ? 'bantime = $banTimeSeconds seconds'
                : 'bantime not found in parsed config',
            fixCommand:
                r'mkdir -p /etc/fail2ban/jail.d && printf "[sshd]\nenabled = true\nbantime = 1h\n" > /etc/fail2ban/jail.d/witness-sshd-bantime.conf && systemctl restart fail2ban',
            fixNotes:
                'Writes a dedicated, idempotent drop-in (jail.d/witness-sshd-bantime.conf) rather than editing the shared jail.local in place, so re-applying is always safe and your existing config is untouched.',
            createdAt: now,
          ),
        );
      }
    } catch (error) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'info',
          findingKey: 'fail2ban_read_error',
          title: 'Could not run fail2ban-client',
          description: 'Encountered an error executing fail2ban-client: $error',
          whyItMatters: 'Cannot assess fail2ban configurations.',
          createdAt: now,
        ),
      );
    }

    return findings;
  }
}
