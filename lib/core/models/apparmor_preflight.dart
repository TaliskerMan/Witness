/// Encapsulates the results of the AppArmor pre-flight safety detector.
/// All fields are read-only system observations — nothing has been changed.
class AppArmorPreflight {
  /// True if /etc/apparmor.d/usr.sbin.sshd exists on disk.
  final bool sshdProfilePresent;

  /// True if sshd_config contains directives that the stock SSHD AppArmor
  /// profile may not permit (e.g. non-standard AuthorizedKeysFile,
  /// ChrootDirectory).
  final bool sshNonStandardConfig;

  /// True if `snap list` succeeds and returns at least one package.
  final bool snapsPresent;

  /// True if any AppArmor profiles are already in enforce mode.
  final bool enforceProfilesPresent;

  /// True if an active SSH session or headless environment is detected.
  final bool isRemoteSession;

  /// Names of profiles currently in enforce mode.
  final List<String> enforceProfileNames;

  /// Names of installed snap packages.
  final List<String> snapPackages;

  // Evidence strings for display in the UI
  final String sshdEvidence;
  final String snapsEvidence;
  final String enforceEvidence;
  final String remoteEvidence;

  const AppArmorPreflight({
    required this.sshdProfilePresent,
    required this.sshNonStandardConfig,
    required this.snapsPresent,
    required this.enforceProfilesPresent,
    required this.isRemoteSession,
    required this.enforceProfileNames,
    required this.snapPackages,
    required this.sshdEvidence,
    required this.snapsEvidence,
    required this.enforceEvidence,
    required this.remoteEvidence,
  });

  /// True if the preflight detected any significant risk factor.
  bool get hasRisks =>
      sshdProfilePresent ||
      snapsPresent ||
      enforceProfilesPresent ||
      isRemoteSession;

  /// The overall risk level string for UI colouring.
  String get riskLevel {
    if (isRemoteSession && (sshdProfilePresent || sshNonStandardConfig)) {
      return 'critical';
    }
    if (isRemoteSession || sshNonStandardConfig) return 'high';
    if (snapsPresent || enforceProfilesPresent) return 'medium';
    return 'low';
  }
}
