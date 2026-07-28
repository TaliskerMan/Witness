import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that audits Linux kernel network parameters (sysctl variables).
class SysctlModule extends ScanModule {
  @override
  String get domain => 'Sysctl';

  @override
  String get displayName => 'Kernel Network Parameters';

  @override
  bool get requiresPrivilege => true;

  Future<String?> _getSysctlValue(String key) async {
    try {
      final result = await Process.run('sysctl', [key]);
      if (result.exitCode == 0) {
        // Output looks like "net.ipv4.conf.all.rp_filter = 2"
        final output = result.stdout.toString().trim();
        final parts = output.split('=');
        if (parts.length == 2) {
          return parts[1].trim();
        }
      }
    } catch (error) {
      // Ignored, handled below
    }
    return null;
  }

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    final rpFilter = await _getSysctlValue('net.ipv4.conf.all.rp_filter');
    // rp_filter = 1 (Strict) or 2 (Loose) are acceptable, 0 is disabled. Usually we want 1 or 2.
    // CIS benchmarks often recommend 1. Let's flag if it is 0.
    if (rpFilter == '0') {
      findings.add(
        Finding(
          domain: domain,
          severity: 'medium',
          findingKey: 'sysctl_rp_filter',
          title: 'Reverse Path Filtering is disabled',
          description:
              'Reverse path filtering (rp_filter) is disabled for IPv4.',
          whyItMatters:
              'Enabling reverse path filtering helps prevent IP spoofing attacks by dropping packets with un-routable source addresses.',
          rawEvidence: 'net.ipv4.conf.all.rp_filter = 0',
          fixCommand:
              'echo "net.ipv4.conf.all.rp_filter=1" > /etc/sysctl.d/99-witness-rp-filter.conf && sysctl --system',
          fixNotes:
              'This sets strict reverse path filtering in its own drop-in file (99-witness-rp-filter.conf) and reloads sysctl.',
          createdAt: now,
        ),
      );
    }

    final acceptSourceRoute =
        await _getSysctlValue('net.ipv4.conf.all.accept_source_route');
    if (acceptSourceRoute == '1') {
      findings.add(
        Finding(
          domain: domain,
          severity: 'medium',
          findingKey: 'sysctl_accept_source_route',
          title: 'Source Routing is accepted',
          description:
              'The system accepts IPv4 packets with source routing options.',
          whyItMatters:
              'Source routing can be used to bypass network routing tables and security controls.',
          rawEvidence: 'net.ipv4.conf.all.accept_source_route = 1',
          fixCommand:
              'echo "net.ipv4.conf.all.accept_source_route=0" > /etc/sysctl.d/99-witness-source-route.conf && sysctl --system',
          fixNotes:
              'This disables source routing in its own drop-in file (99-witness-source-route.conf) and reloads sysctl.',
          createdAt: now,
        ),
      );
    }

    final ignoreBroadcasts =
        await _getSysctlValue('net.ipv4.icmp_echo_ignore_broadcasts');
    if (ignoreBroadcasts == '0') {
      findings.add(
        Finding(
          domain: domain,
          severity: 'low',
          findingKey: 'sysctl_ignore_broadcasts',
          title: 'ICMP Broadcast Echo is enabled',
          description:
              'The system responds to ICMP echo requests sent to broadcast addresses.',
          whyItMatters:
              'Responding to broadcast ICMP requests can be used in Smurf attacks to amplify denial-of-service (DoS) attacks.',
          rawEvidence: 'net.ipv4.icmp_echo_ignore_broadcasts = 0',
          fixCommand:
              'echo "net.ipv4.icmp_echo_ignore_broadcasts=1" > /etc/sysctl.d/99-witness-icmp-broadcast.conf && sysctl --system',
          fixNotes:
              'This configures the system to ignore ICMP broadcast requests in its own drop-in file (99-witness-icmp-broadcast.conf) and reloads sysctl.',
          createdAt: now,
        ),
      );
    }

    // Check if sysctl couldn't be read at all
    if (rpFilter == null &&
        acceptSourceRoute == null &&
        ignoreBroadcasts == null) {
      findings.add(
        Finding(
          domain: domain,
          severity: 'info',
          findingKey: 'sysctl_read_error',
          title: 'Could not read sysctl parameters',
          description:
              'Failed to read kernel network parameters using the `sysctl` command.',
          whyItMatters:
              'Cannot assess kernel network security without reading these parameters.',
          createdAt: now,
        ),
      );
    }

    return findings;
  }
}
