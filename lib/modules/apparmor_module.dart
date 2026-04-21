import 'dart:io';

import '../core/models/finding.dart';
import '../core/models/apparmor_preflight.dart';
import 'scan_module.dart';

class ApparmorModule extends ScanModule {
  @override
  String get domain => 'AppArmor';

  @override
  String get displayName => 'Mandatory Access Control';

  @override
  bool get requiresPrivilege => true;

  // ---------------------------------------------------------------------------
  // Pre-flight detector — runs read-only checks before any remediation
  // ---------------------------------------------------------------------------

  /// Performs all pre-flight safety checks and returns a result object that
  /// summarises every risk factor found on this system.
  static Future<AppArmorPreflight> runPreflight() async {
    bool sshdProfilePresent = false;
    bool sshNonStandardConfig = false;
    bool snapsPresent = false;
    bool enforceProfilesPresent = false;
    bool isRemoteSession = false;
    final List<String> enforceProfileNames = [];
    final List<String> snapPackages = [];
    String sshdEvidence = '';
    String snapsEvidence = '';
    String enforceEvidence = '';
    String remoteEvidence = '';

    // 1. Check for remote session (no display / SSH_CLIENT env var set)
    final sshClient = Platform.environment['SSH_CLIENT'];
    final sshTty = Platform.environment['SSH_TTY'];
    final display = Platform.environment['DISPLAY'];
    final waylandDisplay = Platform.environment['WAYLAND_DISPLAY'];
    if (sshClient != null || sshTty != null) {
      isRemoteSession = true;
      remoteEvidence =
          'SSH_CLIENT=${sshClient ?? ''}, SSH_TTY=${sshTty ?? ''}.';
    } else if (display == null && waylandDisplay == null) {
      // No GUI display — likely headless / server
      isRemoteSession = true;
      remoteEvidence = 'No DISPLAY or WAYLAND_DISPLAY variable detected.';
    }

    // 2. Check for SSHD AppArmor profile on disk
    final sshdProfilePath = File('/etc/apparmor.d/usr.sbin.sshd');
    if (await sshdProfilePath.exists()) {
      sshdProfilePresent = true;
      sshdEvidence = 'Profile found at /etc/apparmor.d/usr.sbin.sshd.';

      // Check for non-standard sshd_config settings that a strict profile
      // may not allow (AuthorizedKeysFile outside ~/.ssh, ChrootDirectory,
      // custom Match blocks with ForceCommand).
      final sshdConfig = File('/etc/ssh/sshd_config');
      if (await sshdConfig.exists()) {
        final content = await sshdConfig.readAsString();
        if (RegExp(r'AuthorizedKeysFile\s+(?!\.ssh/authorized_keys)',
                caseSensitive: false)
            .hasMatch(content)) {
          sshNonStandardConfig = true;
          sshdEvidence +=
              ' Non-standard AuthorizedKeysFile directive detected.';
        }
        if (RegExp(r'^ChrootDirectory', multiLine: true, caseSensitive: false)
            .hasMatch(content)) {
          sshNonStandardConfig = true;
          sshdEvidence += ' ChrootDirectory directive detected.';
        }
      }
    }

    // 3. Check for installed snap packages
    try {
      final snapResult = await Process.run('snap', ['list']);
      if (snapResult.exitCode == 0) {
        final lines = snapResult.stdout.toString().split('\n');
        // First line is a header; real packages start at index 1
        for (final line in lines.skip(1)) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) continue;
          final name = trimmed.split(RegExp(r'\s+')).first;
          snapPackages.add(name);
        }
        if (snapPackages.isNotEmpty) {
          snapsPresent = true;
          snapsEvidence =
              '${snapPackages.length} snap package(s) found: ${snapPackages.take(5).join(', ')}${snapPackages.length > 5 ? '…' : ''}.';
        }
      }
    } catch (_) {
      // snap binary not found — no snaps present
    }

    // 4. Check for profiles already in enforce mode via aa-status
    try {
      // aa-status requires root; fall back to parsing /sys if unavailable
      final aaResult = await Process.run('aa-status', ['--json']);
      if (aaResult.exitCode == 0) {
        // Very basic parse — look for enforce section
        final raw = aaResult.stdout.toString();
        // Regex captures profile names listed under "enforce"
        final enforceSection =
            RegExp(r'"enforce"\s*:\s*\[(.*?)\]', dotAll: true)
                .firstMatch(raw);
        if (enforceSection != null) {
          final namesRaw = enforceSection.group(1) ?? '';
          final names = RegExp(r'"([^"]+)"')
              .allMatches(namesRaw)
              .map((m) => m.group(1)!)
              .toList();
          enforceProfileNames.addAll(names);
          if (names.isNotEmpty) {
            enforceProfilesPresent = true;
            enforceEvidence =
                '${names.length} profile(s) in enforce mode: ${names.take(3).join(', ')}${names.length > 3 ? '…' : ''}.';
          }
        }
      } else {
        // aa-status returned non-zero — AppArmor not running; look at profile
        // files on disk for any that have explicit "enforce" flags
        final profileDir = Directory('/etc/apparmor.d');
        if (await profileDir.exists()) {
          await for (final entity in profileDir.list()) {
            if (entity is File) {
              final content = await entity.readAsString().catchError((_) => '');
              if (content.contains('flags=(enforce)')) {
                enforceProfilesPresent = true;
                enforceProfileNames.add(entity.path.split('/').last);
              }
            }
          }
          if (enforceProfileNames.isNotEmpty) {
            enforceEvidence =
                '${enforceProfileNames.length} profile file(s) with enforce flag: ${enforceProfileNames.take(3).join(', ')}${enforceProfileNames.length > 3 ? '…' : ''}.';
          }
        }
      }
    } catch (_) {
      // Cannot determine — treat as unknown, do not block user
    }

    return AppArmorPreflight(
      sshdProfilePresent: sshdProfilePresent,
      sshNonStandardConfig: sshNonStandardConfig,
      snapsPresent: snapsPresent,
      enforceProfilesPresent: enforceProfilesPresent,
      isRemoteSession: isRemoteSession,
      enforceProfileNames: enforceProfileNames,
      snapPackages: snapPackages,
      sshdEvidence: sshdEvidence,
      snapsEvidence: snapsEvidence,
      enforceEvidence: enforceEvidence,
      remoteEvidence: remoteEvidence,
    );
  }

  // ---------------------------------------------------------------------------
  // Main scan
  // ---------------------------------------------------------------------------

  @override
  Future<List<Finding>> run() async {
    final findings = <Finding>[];
    final now = DateTime.now();

    // Check if AppArmor is installed
    final aaStatusBinary = File('/usr/sbin/aa-status');
    if (!await aaStatusBinary.exists()) {
      findings.add(Finding(
        domain: domain,
        severity: 'high',
        findingKey: 'apparmor_not_installed',
        title: 'AppArmor is not installed',
        description:
            'The aa-status binary was not found, indicating AppArmor may not '
            'be installed on this system.',
        whyItMatters:
            'Mandatory Access Control (MAC) limits the privileges of '
            'applications, greatly reducing the blast radius of a compromised '
            'service.',
        rawEvidence: 'Binary /usr/sbin/aa-status not found.',
        // No fixCommand — installation is low-risk but still requires a reboot
        // to load the kernel module. We provide guidance only.
        fixCommand: null,
        fixNotes:
            'To install AppArmor, run:\n'
            '  sudo apt-get install -y apparmor apparmor-utils\n'
            'Then reboot to ensure the kernel module is loaded. Do NOT enable '
            'enforce mode immediately — use complain mode first and monitor '
            'logs for 24–48 hours.',
        createdAt: now,
      ));
      return findings;
    }

    // Check AppArmor status
    try {
      final result = await Process.run('aa-status', []);
      if (result.exitCode != 0) {
        // AppArmor is installed but disabled — this is the critical finding.
        // We intentionally DO NOT provide a fixCommand here. The UI routes
        // this findingKey to the AppArmorDetailScreen which runs the preflight
        // detector and walks the user through a multi-step guided process.
        findings.add(Finding(
          domain: domain,
          severity: 'high',
          findingKey: 'apparmor_disabled',
          title: 'AppArmor is disabled',
          description:
              'AppArmor is installed but is not currently active. Enabling it '
              'without a preflight check could restrict applications, break '
              'Snap packages, or — on remote systems — lock you out via SSH.',
          whyItMatters:
              'Without AppArmor, applications run with standard Linux '
              'Discretionary Access Control only. Enabling it adds a '
              'Mandatory Access Control layer. However, this must be done '
              'carefully to avoid unintended consequences.',
          rawEvidence:
              'aa-status exit code: ${result.exitCode}\n${result.stderr}',
          // fixCommand deliberately null — remediation handled by
          // AppArmorDetailScreen after preflight checks pass.
          fixCommand: null,
          fixNotes:
              'Tap this finding to run the safety pre-flight check before '
              'any action is taken. Complain mode will be enabled first so '
              'you can observe policy denials without blocking anything.',
          createdAt: now,
        ));
      } else {
        // AppArmor is running — report unconfined processes if any.
        final output = result.stdout.toString();
        final unconfinedMatch =
            RegExp(r'(\d+) processes are unconfined').firstMatch(output);
        if (unconfinedMatch != null) {
          final count =
              int.tryParse(unconfinedMatch.group(1) ?? '0') ?? 0;
          if (count > 0) {
            findings.add(Finding(
              domain: domain,
              severity: 'info',
              findingKey: 'apparmor_unconfined',
              title: 'Unconfined Processes Detected',
              description:
                  '$count process(es) are running without an AppArmor '
                  'profile. They operate under standard DAC rules only.',
              whyItMatters:
                  'Unconfined processes are not restricted by AppArmor and '
                  'have full access to resources permitted by their UID.',
              rawEvidence: unconfinedMatch.group(0) ?? '',
              fixCommand: null,
              fixNotes:
                  'Run `sudo aa-status` to identify unconfined processes. '
                  'Install vendor-supplied profiles or author custom ones '
                  'using `aa-genprof <binary>` before moving to enforce mode.',
              createdAt: now,
            ));
          }
        }

        // Check for complain-mode profiles (advisory — they should eventually
        // move to enforce once validated).
        final complainMatch =
            RegExp(r'(\d+) profiles? (?:are|is) in complain mode')
                .firstMatch(output);
        if (complainMatch != null) {
          final count =
              int.tryParse(complainMatch.group(1) ?? '0') ?? 0;
          if (count > 0) {
            findings.add(Finding(
              domain: domain,
              severity: 'info',
              findingKey: 'apparmor_complain_mode',
              title: '$count Profile(s) in Complain Mode',
              description:
                  '$count AppArmor profile(s) are logging violations but '
                  'not blocking them. Review the logs and move to enforce '
                  'mode when you are confident no legitimate access is denied.',
              whyItMatters:
                  'Complain mode is a safe intermediate step. Profiles left '
                  'in complain mode indefinitely provide no active protection.',
              rawEvidence: complainMatch.group(0) ?? '',
              fixCommand: null,
              fixNotes:
                  'Review: journalctl -xe | grep apparmor\n'
                  'Enforce a specific profile when ready:\n'
                  '  sudo aa-enforce /etc/apparmor.d/<profile>',
              createdAt: now,
            ));
          }
        }
      }
    } catch (e) {
      findings.add(Finding(
        domain: domain,
        severity: 'info',
        findingKey: 'apparmor_check_error',
        title: 'AppArmor check failed',
        description: 'Failed to run aa-status: $e',
        whyItMatters: 'Cannot verify Mandatory Access Control status.',
        createdAt: now,
      ));
    }

    return findings;
  }
}
