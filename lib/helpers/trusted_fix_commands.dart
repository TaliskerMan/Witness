/// The complete list of commands the app will ever run as root through "Apply Fix".
///
/// A finding's `fixCommand` is stored in the user-owned SQLite database, so the
/// stored value is untrusted. [TrustedFixCommands.contains] is checked again at
/// the moment of execution, which means a command edited or injected into the
/// database is refused instead of being run by pkexec.
///
/// Every entry must be copied exactly from a `fixCommand:` in `lib/modules`.
/// `test/fix_command_invariant_test.dart` fails the build when the two differ,
/// so the list cannot drift.
class TrustedFixCommands {
  const TrustedFixCommands._();

  static const Set<String> all = {
    // fail2ban_module.dart
    'apt-get install -y fail2ban && systemctl enable --now fail2ban',
    // fail2ban_module.dart
    r'mkdir -p /etc/fail2ban/jail.d && printf "[sshd]\nenabled = true\nmaxretry = 3\n" > /etc/fail2ban/jail.d/witness-sshd-maxretry.conf && systemctl restart fail2ban',
    // fail2ban_module.dart
    r'mkdir -p /etc/fail2ban/jail.d && printf "[sshd]\nenabled = true\nbantime = 1h\n" > /etc/fail2ban/jail.d/witness-sshd-bantime.conf && systemctl restart fail2ban',
    // file_permissions_module.dart
    'chmod 640 /etc/shadow && chown root:shadow /etc/shadow',
    // file_permissions_module.dart
    'chmod 644 /etc/passwd && chown root:root /etc/passwd',
    // packages_module.dart
    'apt-get install -y unattended-upgrades && dpkg-reconfigure --priority=low unattended-upgrades',
    // packages_module.dart
    'apt-get update && apt-get upgrade -y',
    // packages_module.dart
    'snap refresh',
    // packages_module.dart
    'flatpak update -y',
    // ssh_module.dart
    'sed -i -E "s/^#?PermitRootLogin.*/PermitRootLogin no/" /etc/ssh/sshd_config && systemctl restart sshd',
    // ssh_module.dart
    'sed -i -E "s/^#?PasswordAuthentication.*/PasswordAuthentication no/" /etc/ssh/sshd_config && systemctl restart sshd',
    // ssh_module.dart
    'sed -i -E "s/^#?PermitEmptyPasswords.*/PermitEmptyPasswords no/" /etc/ssh/sshd_config && systemctl restart sshd',
    // sysctl_module.dart
    'echo "net.ipv4.conf.all.rp_filter=1" > /etc/sysctl.d/99-witness-rp-filter.conf && sysctl --system',
    // sysctl_module.dart
    'echo "net.ipv4.conf.all.accept_source_route=0" > /etc/sysctl.d/99-witness-source-route.conf && sysctl --system',
    // sysctl_module.dart
    'echo "net.ipv4.icmp_echo_ignore_broadcasts=1" > /etc/sysctl.d/99-witness-icmp-broadcast.conf && sysctl --system',
    // ufw_module.dart
    'apt-get install -y ufw && ufw enable',
    // ufw_module.dart
    'ufw --force enable',
    // ufw_module.dart
    'ufw default deny incoming',
  };

  /// True only when [command] is exactly one of the built-in fix commands.
  static bool contains(String? command) => command != null && all.contains(command);
}
