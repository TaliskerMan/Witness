import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'controllers/settings_controller.dart';
import 'services/witness_service.dart';
import 'data/knowledge_base.dart';
import 'ui/help_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settingsController = SettingsController(prefs);

  runApp(WitnessApp(settingsController: settingsController));
}

class WitnessApp extends StatelessWidget {
  const WitnessApp({super.key, required this.settingsController});

  final SettingsController settingsController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (BuildContext context, Widget? child) {
        // We use settingsController.fontSize as a text scaling multiplier 
        // relative to a base standard of 14.0 to scale ALL app text evenly.
        final double scaleFactor = settingsController.fontSize / 14.0;
        
        return MaterialApp(
          title: 'Witness',
          themeMode: settingsController.themeMode,
          theme: ThemeData.light().copyWith(
            textTheme: Typography.englishLike2018.apply(
              fontSizeFactor: scaleFactor,
              bodyColor: Colors.black87,
              displayColor: Colors.black87,
            ),
          ),
          darkTheme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xFF0F172A),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF38BDF8),
              brightness: Brightness.dark,
            ),
            cardColor: const Color(0xFF1E293B),
            textTheme: Typography.englishLike2018.apply(
              fontSizeFactor: scaleFactor,
              bodyColor: Colors.white.withValues(alpha: 0.9),
              displayColor: Colors.white,
            ),
          ),
          home: DashboardView(settingsController: settingsController),
        );
      },
    );
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.controller});
  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Theme Configuration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => DropdownButtonFormField<ThemeMode>(
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'App Theme'),
              initialValue: controller.themeMode,
              onChanged: controller.updateThemeMode,
              items: const [
                DropdownMenuItem(value: ThemeMode.system, child: Text('System Default')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light Theme')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark Theme')),
              ],
            ),
          ),
          const SizedBox(height: 48),
          const Text('Interface Font Size', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Column(
              children: [
                Text('Current Base Size: ${controller.fontSize.toInt()}pt', style: const TextStyle(fontSize: 16)),
                Slider(
                  value: controller.fontSize,
                  min: 8.0,
                  max: 19.0,
                  divisions: 11,
                  label: '${controller.fontSize.toInt()}',
                  onChanged: (val) {
                    controller.updateFontSize(val);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardView extends StatefulWidget {
  const DashboardView({super.key, required this.settingsController});
  final SettingsController settingsController;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final WitnessService _service = WitnessService();
  bool _isLoading = false;
  Map<String, dynamic>? _scanResult;
  String? _errorMessage;

  Future<void> _runScan({bool saveSnapshot = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _service.checkSystem(saveSnapshot: saveSnapshot);

    setState(() {
      _isLoading = false;
      if (result['status'] == 'success') {
        _scanResult = result['data'];
        final snapshotPath = _scanResult!['snapshot_saved'];
        if (snapshotPath != null && mounted) {
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(
             content: Text('Immutable Snapshot Saved: $snapshotPath'),
             backgroundColor: Colors.blueAccent,
           ));
        }
      } else {
        _errorMessage = result['message'] ?? 'Unknown Error';
      }
    });
  }

  Future<void> _exportCsv() async {
    if (_scanResult == null) return;
    setState(() => _isLoading = true);
    final Map<String, dynamic> allProcesses = _scanResult!['root_processes']['all_processes'] ?? {};
    final path = await _service.exportToCSV(allProcesses);
    setState(() => _isLoading = false);
    if (!mounted) return;
    if (path != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Successfully exported to $path'), backgroundColor: Colors.green));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to export CSV.'), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _acceptAnomaly(String processKey) async {
    setState(() => _isLoading = true);
    final success = await _service.allowProcess(processKey);
    if (success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to your local allowlist instantly!'), backgroundColor: Colors.green));
      setState(() {
        _isLoading = false;
        final rootData = _scanResult!['root_processes'];
        List anomalies = List.from(rootData['anomalies']);
        anomalies.removeWhere((a) => a['process_key'] == processKey);
        _scanResult!['root_processes']['anomalies'] = anomalies;
        if (anomalies.isEmpty) _scanResult!['root_processes']['warning'] = false;
      });
    } else {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(        content: Text('Error saving to ~/.config/witness_allowlist.json'),
        backgroundColor: Colors.redAccent,
      ));
    }
  }

  Future<void> _isolateAnomaly(int pid, String processKey) async {
    setState(() => _isLoading = true);
    
    // We isolate and instantly kill the offending process by default for maximum security
    final response = await _service.isolateProcess(pid, killProcess: true);
    
    if (response['status'] == 'success') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(response['message'] ?? 'Threat Quarantined.'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
      ));
      
      setState(() {
        _isLoading = false;
        final rootData = _scanResult!['root_processes'];
        List anomalies = List.from(rootData['anomalies']);
        anomalies.removeWhere((a) => a['process_key'] == processKey);
        
        _scanResult!['root_processes']['anomalies'] = anomalies;
        if (anomalies.isEmpty) _scanResult!['root_processes']['warning'] = false;
      });
    } else {
      setState(() => _isLoading = false);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Quarantine Failed', style: TextStyle(color: Colors.redAccent)),
          content: Text(response['message'] ?? 'Unknown error occurred during SIGSTOP.'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
        )
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Witness Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (ctx) => const HelpView(),
            )),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (ctx) => SettingsView(controller: widget.settingsController),
            )),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderActions(),
                const SizedBox(height: 32),
                if (_errorMessage != null) _buildErrorBanner(),
                if (_isLoading) const Expanded(child: Center(child: CircularProgressIndicator())),
                if (!_isLoading && _scanResult != null)
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildGeneralInfo(),
                          const SizedBox(height: 24),
                          _buildProcessCard(),
                          const SizedBox(height: 24),
                          _buildAccountsCard(),
                          const SizedBox(height: 24),
                          _buildAuthLogCard(),
                        ],
                      ),
                    ),
                  ),
                if (!_isLoading && _scanResult == null && _errorMessage == null)
                  const Expanded(
                    child: Center(
                      child: Text(
                        'No scan run yet. Click "Initiate Audit" to begin.',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ),
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderActions() {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 16,
      children: [
        const Text('System Security Overview', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_scanResult != null)
              OutlinedButton.icon(
                onPressed: _isLoading ? null : () => _runScan(saveSnapshot: true),
                icon: const Icon(Icons.archive),
                label: const Text('Archive Snapshot'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Colors.blueAccent),
                ),
              ),
            if (_scanResult != null) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _exportCsv,
                icon: const Icon(Icons.download),
                label: const Text('Export CSV'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Color(0xFF38BDF8)),
                ),
              ),
            ],
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _runScan(saveSnapshot: false),
              icon: const Icon(Icons.security),
              label: const Text('Initiate Audit'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF38BDF8),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 16),
          Expanded(child: Text(_errorMessage!, style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
  }

  Widget _buildGeneralInfo() {
    final bootTimeRaw = _scanResult!['boot_time'];
    DateTime bootTime = DateTime.parse(bootTimeRaw);
    final formattedBootTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(bootTime);

    return _StatCard(
      title: 'System Uptime',
      icon: Icons.computer,
      iconColor: Colors.blueAccent,
      child: Text('Booted at: $formattedBootTime', style: const TextStyle(fontSize: 16, color: Colors.white70)),
    );
  }

  Widget _buildProcessCard() {
    final rootData = _scanResult!['root_processes'];
    final count = rootData['count'];
    final anomalies = List<Map<String, dynamic>>.from(rootData['anomalies'] ?? []);
    final isNewBaseline = rootData['is_new_baseline'] == true;
    final isWarning = rootData['warning'] == true;

    return _StatCard(
      title: 'Root Processes Analysis',
      icon: Icons.memory,
      iconColor: isWarning ? Colors.redAccent : Colors.greenAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('$count', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isWarning ? Colors.redAccent : Colors.greenAccent)),
              const SizedBox(width: 8),
              const Text('processes monitored', style: TextStyle(fontSize: 14, color: Colors.white70)),
            ],
          ),
          if (isNewBaseline)
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: _buildBadge('Initial Baseline Captured!', Icons.camera_alt, Colors.amber),
            ),
          if (anomalies.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Detected Anomalies:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.redAccent)),
            const SizedBox(height: 8),
            ...anomalies.map((a) {
              final String pKey = a['process_key'] ?? '';
              final String processName = a['process'] ?? '';
              final String? kbContext = KnowledgeBase.getContext(processName);

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('${a['type']} - $processName', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(a['details'], style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          if (kbContext != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.blueAccent.withValues(alpha: 0.15),
                                border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.4)),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.info_outline, color: Colors.lightBlueAccent, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(kbContext, style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 13, height: 1.3))),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (pKey.isNotEmpty && pKey != 'error')
                      Padding(
                        padding: const EdgeInsets.only(left: 12.0),
                        child: Column(
                          children: [
                            TextButton.icon(
                              style: TextButton.styleFrom(foregroundColor: Colors.greenAccent),
                              onPressed: () => _acceptAnomaly(pKey),
                              icon: const Icon(Icons.check_circle_outline, size: 20),
                              label: const Text('Accept & Ignore'),
                            ),
                            if (a['pid'] != null) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.amber,
                                  side: const BorderSide(color: Colors.amber),
                                ),
                                onPressed: () => _isolateAnomaly(a['pid'], pKey),
                                icon: const Icon(Icons.shield, size: 20),
                                label: const Text('Quarantine'),
                              ),
                            ]
                          ],
                        ),
                      )
                  ],
                ),
              );
            }),
          ] else if (!isNewBaseline) ...[
            const SizedBox(height: 16),
            _buildBadge('No anomalies mapped against baseline.', Icons.check_circle, Colors.greenAccent),
          ]
        ],
      ),
    );
  }

  Widget _buildAuthLogCard() {
    final authData = _scanResult!['auth_log'];
    final error = authData['error'];
    final isWarning = authData['warning'] == true;

    if (error != null) {
      return _StatCard(
        title: 'Authentication Logs',
        icon: Icons.lock_outline,
        iconColor: Colors.redAccent,
        child: Text('Error reading logs: $error', style: const TextStyle(color: Colors.redAccent)),
      );
    }

    final logins = authData['failed_logins_last_hour'];
    final newUsers = authData['new_users_today'];

    return _StatCard(
      title: 'Authentication Logs',
      icon: Icons.admin_panel_settings,
      iconColor: isWarning ? Colors.redAccent : Colors.greenAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAuthStatRow('Failed Logins (Last Hour)', logins.toString(), logins > 5 ? Colors.redAccent : Colors.white),
          const SizedBox(height: 12),
          _buildAuthStatRow('New Users Created (Today)', newUsers.toString(), newUsers > 0 ? Colors.amber : Colors.white),
        ],
      ),
    );
  }

  Widget _buildAccountsCard() {
    if (!_scanResult!.containsKey('accounts')) return const SizedBox.shrink();
    
    final accountData = _scanResult!['accounts'];
    final count = accountData['count'];
    final anomalies = List<Map<String, dynamic>>.from(accountData['anomalies'] ?? []);
    final isWarning = accountData['warning'] == true;

    return _StatCard(
      title: 'System Accounts Audit',
      icon: Icons.people_outline,
      iconColor: isWarning ? Colors.redAccent : Colors.greenAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('$count', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isWarning ? Colors.redAccent : Colors.greenAccent)),
              const SizedBox(width: 8),
              const Text('users enumerated', style: TextStyle(fontSize: 14, color: Colors.white70)),
            ],
          ),
          if (anomalies.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Account Risks Detected:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.redAccent)),
            const SizedBox(height: 8),
            ...anomalies.map((a) {
              final String pKey = a['process_key'] ?? '';
              final String processName = a['process'] ?? '';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('${a['type']} - $processName', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(a['details'], style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    ),
                    if (pKey.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 12.0),
                        child: TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: Colors.greenAccent),
                          onPressed: () => _acceptAnomaly(pKey), // Shares allowlist logic
                          icon: const Icon(Icons.check_circle_outline, size: 20),
                          label: const Text('Accept Risk'),
                        ),
                      )
                  ],
                ),
              );
            }),
          ] else ...[
            const SizedBox(height: 16),
            _buildBadge('No UID 0 anomalies or empty passwords detected.', Icons.check_circle, Colors.greenAccent),
          ]
        ],
      ),
    );
  }

  Widget _buildAuthStatRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 16, color: Colors.white70)),
        Text(value, style: TextStyle(fontSize: 18, color: valueColor, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Widget child;

  const _StatCard({required this.title, required this.icon, required this.iconColor, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: iconColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 16),
              Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }
}
