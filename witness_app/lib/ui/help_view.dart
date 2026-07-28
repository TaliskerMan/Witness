import 'package:flutter/material.dart';

class HelpView extends StatelessWidget {
  const HelpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Auditor Instructions')),
      body: ListView(
        padding: const EdgeInsets.all(32),
        children: [
          const Text(
            'Witness V2: Auditor Guide',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.blueAccent,
            ),
          ),
          const SizedBox(height: 24),
          _buildInstructionSection(
            icon: Icons.camera_alt,
            title: '1. Establishing a Baseline',
            content:
                'The first time you run Witness, it captures every root-level process currently running. This snapshot acts as the "known good" state of your system. You will see an amber badge confirming the capture.',
          ),
          _buildInstructionSection(
            icon: Icons.search,
            title: '2. Identifying Anomalies',
            content:
                'Subsequent audits compare active root processes against your baseline. Anomalies are triggered if a completely new process is found, if a process is blacklisted (like netcat or nmap), or if a root process suddenly spawns more than 5 minutes after your system booted.',
          ),
          _buildInstructionSection(
            icon: Icons.check_circle_outline,
            title: '3. Managing False Positives',
            content:
                'Because the Linux kernel dynamically spawns workers (like kworker threads) continuously, you may see safe processes flagged. Use the integrated Knowledge Base provided in the blue tooltip to understand the process. If you determine it is safe, click the green "Accept & Ignore" button to instantly whitelist that process ID. No password required!',
          ),
          _buildInstructionSection(
            icon: Icons.download,
            title: '4. Evidence Gathering',
            content:
                'If you want to evaluate running processes offline, use the "Export CSV" tool at the top of the dashboard. This securely dumps all raw psutil measurements directly to your ~/Downloads folder for spreadsheet review.',
          ),
          _buildInstructionSection(
            icon: Icons.shield,
            title: '5. Upcoming Feature: Sandboxing',
            content:
                'If you identify a genuinely rogue process, the upcoming Quarantine interface will use SIGSTOP to freeze its execution in RAM, allowing Witness to copy its binary payload to a secure sandbox for forensic analysis, before securely terminating the threat.',
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionSection({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: Colors.blueAccent),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
