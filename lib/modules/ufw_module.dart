import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that audits Uncomplicated Firewall (UFW) configuration and status.
class UfwModule extends ScanModule {
  @override
  String get domain => 'UFW';

  @override
  String get displayName => 'Uncomplicated Firewall';

  @override
  bool get requiresPrivilege => true;

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    final ufwBinary = File('/usr/sbin/ufw');
    if (!await ufwBinary.exists()) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'high',
          findingKey: 'ufw_not_installed',
          title: 'UFW is not installed',
          description:
              'The Uncomplicated Firewall (UFW) is not installed on this system.',
          whyItMatters:
              'A firewall is a critical layer of defense that restricts unauthorized network access.',
          rawEvidence: 'Binary /usr/sbin/ufw not found',
          fixCommand: 'apt-get install -y ufw && ufw enable',
          fixNotes:
              'This will install UFW and enable it with default rules (deny incoming, allow outgoing). Ensure your SSH connection is allowed before enabling if applying manually, though the standard ufw enable usually warns you.',
          createdAt: now,
        ),
      );
      return findings;
    }

    var isEnabled = false;
    final ufwConfFile = File('/etc/ufw/ufw.conf');
    if (await ufwConfFile.exists()) {
      try {
        final lines = await ufwConfFile.readAsLines();
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('#')) continue;
          if (trimmed.toLowerCase().replaceAll('"', '').replaceAll("'", '') ==
              'enabled=yes') {
            isEnabled = true;
            break;
          }
        }
      } catch (error) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'info',
            findingKey: 'ufw_conf_read_error',
            title: 'Could not read UFW config',
            description:
                'Encountered an error reading /etc/ufw/ufw.conf: $error',
            whyItMatters:
                'Cannot assess UFW status without reading the configuration file.',
            createdAt: now,
          ),
        );
      }
    }

    if (!isEnabled) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'high',
          findingKey: 'ufw_disabled',
          title: 'UFW is disabled',
          description:
              'The Uncomplicated Firewall (UFW) is installed but currently inactive.',
          whyItMatters: 'An inactive firewall provides no network protection.',
          rawEvidence: 'ENABLED=yes not found in /etc/ufw/ufw.conf',
          fixCommand: 'ufw --force enable',
          fixNotes:
              'This enables UFW without prompting. Make sure you have an allow rule for your SSH port (e.g. ufw allow 22) to avoid being locked out.',
          createdAt: now,
        ),
      );
    }

    var defaultDeny = false;
    final defaultUfwFile = File('/etc/default/ufw');
    if (await defaultUfwFile.exists()) {
      try {
        final lines = await defaultUfwFile.readAsLines();
        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('#')) continue;

          if (trimmed.toUpperCase().startsWith('DEFAULT_INPUT_POLICY=')) {
            final policy = trimmed
                .split('=')[1]
                .replaceAll('"', '')
                .replaceAll("'", '')
                .trim();
            if (policy == 'DROP' || policy == 'DENY') {
              defaultDeny = true;
            }
          }
        }
      } catch (error) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'info',
            findingKey: 'ufw_default_read_error',
            title: 'Could not read UFW defaults',
            description:
                'Encountered an error reading /etc/default/ufw: $error',
            whyItMatters: 'Cannot assess UFW default policies.',
            createdAt: now,
          ),
        );
      }
    }

    if (!defaultDeny) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'medium',
          findingKey: 'ufw_default_allow',
          title: 'Default incoming policy is not DENY',
          description:
              'UFW is not configured to drop or deny incoming connections by default.',
          whyItMatters:
              'A secure firewall defaults to denying all unsolicited traffic, only allowing explicitly permitted services.',
          rawEvidence:
              'DEFAULT_INPUT_POLICY is not DROP or DENY in /etc/default/ufw',
          fixCommand: 'ufw default deny incoming',
          fixNotes:
              'This changes the default incoming policy to deny. Ensure required ports are explicitly allowed.',
          createdAt: now,
        ),
      );
    }

    return findings;
  }
}
