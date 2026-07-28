class KnowledgeBase {
  static const Map<String, String> _processDescriptions = {
    'kworker':
        'Kernel Worker. A fundamental Linux kernel thread handling hardware interrupts, memory (mm), or power events. Safe to accept.',
    'systemd':
        'The primary Linux init system that bootstraps user space and manages all other system services. Required by the OS.',
    'sshd':
        'Secure Shell Daemon. Handles incoming remote login connections. Normal for servers, but potentially risky if unexpected on a desktop.',
    'dbus-daemon':
        'Desktop Bus. Facilitates communication between multiple desktop applications and the OS.',
    'nc':
        'WARNING: Netcat. A networking utility frequently used by attackers to open unauthorized remote shells.',
    'nmap':
        'WARNING: Network Mapper. Often used to scan networks for open ports or vulnerabilities.',
    'sqlmap': 'WARNING: Automated SQL injection tool.',
    'bash':
        'The standard shell. Running as root might be normal if you are actively using the terminal.',
    'cron': 'The time-based job scheduler executing tasks in the background.',
    'cupsd': 'Common UNIX Printing System daemon. Handles printing requests.',
    'dockerd': 'The Docker daemon responsible for managing containers.',
    'NetworkManager':
        'Manages network connections and networking interfaces automatically.',
    'polkitd':
        'PolicyKit Authentication Agent. Used for managing system-wide privileges (like showing sudo prompts).',
    'rsyslogd':
        'System logging daemon. Safely writes system messages to /var/log/.',
    'containerd': 'Industry-standard container runtime used by Docker.',
    'snapd': 'The background service that manages canonical Snap packages.',
    'wpa_supplicant': 'Responsible for connecting to encrypted Wi-Fi networks.',
    'fwupd': 'Firmware update daemon handling secure firmware flashes.',
    'sssd':
        'System Security Services Daemon. Provides access to remote identity and authentication resources.',
    'nvidia-drm':
        'NVIDIA Direct Rendering Manager kernel worker. Completely safe; it manages GPU memory and synchronizes drawing directly with your graphics card and monitor.',
  };

  /// Returns a rich contextual description of the process, or null if unknown.
  static String? getContext(String processName) {
    if (processName.isEmpty) return null;

    final lowerName = processName.toLowerCase();

    // Exact matching or startsWith to catch kworker variations (e.g. kworker/1:2)
    for (final key in _processDescriptions.keys) {
      if (lowerName.startsWith(key.toLowerCase())) {
        return _processDescriptions[key];
      }
    }

    return null;
  }
}
