import 'dart:io';

import 'package:witness/core/models/finding.dart';
import 'package:witness/modules/scan_module.dart';

/// Scan module that audits system packages, pending updates, and automatic upgrades setup.
class PackagesModule extends ScanModule {
  @override
  String get domain => 'Packages';

  @override
  String get displayName => 'Software Packages';

  @override
  bool get requiresPrivilege => false;

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    // 1. Check unattended-upgrades
    try {
      final dpkgResult =
          await Process.run('dpkg', ['-l', 'unattended-upgrades']);
      if (!dpkgResult.stdout.toString().contains('ii  unattended-upgrades')) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'medium',
            findingKey: 'apt_unattended_upgrades_missing',
            title: 'Automatic Security Updates Disabled',
            description:
                'The unattended-upgrades package is not installed or enabled.',
            whyItMatters:
                'Automatic security updates ensure that critical vulnerabilities are patched promptly without manual intervention.',
            rawEvidence: 'dpkg -l unattended-upgrades did not show "ii"',
            fixCommand:
                'apt-get install -y unattended-upgrades && dpkg-reconfigure --priority=low unattended-upgrades',
            fixNotes:
                'Installs and configures unattended-upgrades. You may be prompted to confirm automatic updates configuration.',
            createdAt: now,
          ),
        );
      }
    } catch (error) {
      // dpkg might fail if not an apt-based system, ignore or log
    }

    // 2. Check apt updates
    try {
      final aptResult = await Process.run('apt', ['list', '--upgradable']);
      final lines = aptResult.stdout.toString().trim().split('\n');
      // apt list --upgradable outputs "Listing... Done" first.
      var upgradableCount = 0;
      for (final line in lines) {
        if (line.isNotEmpty && !line.startsWith('Listing...')) {
          upgradableCount++;
        }
      }
      if (upgradableCount > 0) {
        findings.add(
          Finding(
            domain: domain,
            severity: 'medium',
            findingKey: 'apt_updates_available',
            title: 'APT Updates Available',
            description:
                'There are $upgradableCount package(s) with available updates.',
            whyItMatters:
                'Outdated software may contain known security vulnerabilities or bugs.',
            rawEvidence:
                'apt list --upgradable returned $upgradableCount packages',
            fixCommand: 'apt-get update && apt-get upgrade -y',
            fixNotes:
                'Upgrades all installed APT packages to their latest available versions.',
            createdAt: now,
          ),
        );
      }
    } catch (error) {
      // apt not available
    }

    // 3. Check snap updates
    if (await File('/usr/bin/snap').exists() ||
        await File('/bin/snap').exists()) {
      try {
        final snapResult = await Process.run('snap', ['refresh', '--list']);
        // If there are no updates, snap outputs "All snaps up to date." or returns non-zero.
        if (snapResult.exitCode == 0 &&
            !snapResult.stdout.toString().contains('All snaps up to date')) {
          findings.add(
            Finding(
              domain: domain,
              severity: 'low',
              findingKey: 'snap_updates_available',
              title: 'Snap Updates Available',
              description: 'There are pending updates for Snap packages.',
              whyItMatters:
                  'Keeping applications updated ensures you have the latest security patches.',
              rawEvidence: snapResult.stdout.toString().trim(),
              fixCommand: 'snap refresh',
              fixNotes: 'Updates all installed Snap packages.',
              createdAt: now,
            ),
          );
        }
      } catch (error) {
        // snap error
      }
    }

    // 4. Check flatpak updates
    if (await File('/usr/bin/flatpak').exists() ||
        await File('/bin/flatpak').exists()) {
      try {
        final flatpakResult =
            await Process.run('flatpak', ['remote-ls', '--updates']);
        final output = flatpakResult.stdout.toString().trim();
        if (output.isNotEmpty) {
          findings.add(
            Finding(
              domain: domain,
              severity: 'low',
              findingKey: 'flatpak_updates_available',
              title: 'Flatpak Updates Available',
              description: 'There are pending updates for Flatpak packages.',
              whyItMatters:
                  'Keeping flatpaks updated ensures you have the latest security patches for desktop apps.',
              rawEvidence: output,
              fixCommand: 'flatpak update -y',
              fixNotes: 'Updates all installed Flatpak packages.',
              createdAt: now,
            ),
          );
        }
      } catch (error) {
        // flatpak error
      }
    }

    return findings;
  }
}
