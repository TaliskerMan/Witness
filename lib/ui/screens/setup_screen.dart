import 'package:flutter/material.dart';
import 'dart:io' as dart_io;
import 'dart:math' show pow, log;
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_selector/file_selector.dart';
import '../app_state.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _creating = false;
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _totpController = TextEditingController();

  String? _totpSecret;
  String? _provisioningUri;
  String? _selectedVaultPath;

  // Size picker state
  // Preset sizes in bytes: 25 MB, 100 MB, 500 MB, 1 GB, 10 GB, 100 GB, 1 TB, Custom
  static const List<MapEntry<String, int?>> _presets = [
    MapEntry('25 MB',    25  * 1024 * 1024),
    MapEntry('100 MB',   100 * 1024 * 1024),
    MapEntry('500 MB',   500 * 1024 * 1024),
    MapEntry('1 GB',     1   * 1024 * 1024 * 1024),
    MapEntry('10 GB',    10  * 1024 * 1024 * 1024),
    MapEntry('100 GB',   100 * 1024 * 1024 * 1024),
    MapEntry('1 TB',     1000 * 1024 * 1024 * 1024),
    MapEntry('Custom',   null),
  ];

  String _selectedPresetLabel = '100 MB';
  // Slider value: log-scale between log10(25MB) and log10(1TB)
  double _sliderValue = 8.0; // log10(100 MB) ≈ 8.0
  bool _customMode = false;

  int get _selectedMaxBytes {
    if (!_customMode) {
      return _presets.firstWhere((e) => e.key == _selectedPresetLabel).value!;
    }
    // Anti-gravity slider: 10^_sliderValue bytes, clamped [25MB, 1TB]
    return (pow(10, _sliderValue)).round().clamp(25 * 1024 * 1024, 1000 * 1024 * 1024 * 1024);
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1000 * 1024 * 1024 * 1024) return '${(bytes / (1000.0 * 1024 * 1024 * 1024)).toStringAsFixed(1)} TB';
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024.0 * 1024 * 1024)).toStringAsFixed(1)} GB';
    return '${(bytes / (1024.0 * 1024)).toStringAsFixed(0)} MB';
  }

  void _startCreation() async {
    const XTypeGroup typeGroup = XTypeGroup(
      label: 'Vault Files',
      extensions: <String>['vault'],
    );
    final savePath = await getSaveLocation(
      suggestedName: 'my_storage.vault',
      acceptedTypeGroups: <XTypeGroup>[typeGroup],
    );
    if (savePath == null) return;
    
    _selectedVaultPath = savePath.path;
    if (!mounted) return;

    final state = context.read<AppState>();
    _totpSecret = state.totpService.generateSecret();
    state.currentTotpSecret = _totpSecret;
    _provisioningUri = state.totpService.getProvisioningUri('ExternalVault', _totpSecret!);
    setState(() => _creating = true);
  }

  bool _isProcessing = false;

  void _onCompleteSetup() async {
    if (_isProcessing) return;

    if (_passwordController.text.isEmpty || _passwordController.text != _confirmController.text) {
      _showError("Passwords invalid.");
      return;
    }
    
    final state = context.read<AppState>();
    if (!state.totpService.validateCode(_totpSecret!, _totpController.text)) {
      _showError("Invalid TOTP.");
      return;
    }

    if (_selectedVaultPath == null) {
      _showError("No vault path selected.");
      return;
    }

    setState(() => _isProcessing = true);

    try {
      await state.createVault(_selectedVaultPath!, _passwordController.text, maxBytes: _selectedMaxBytes);
    } catch (e, stack) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Debug Trace"),
          content: SingleChildScrollView(child: SelectableText(e.toString() + "\n\n" + stack.toString())),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text("Close"))],
        ),
      );
      _showError(e.toString());
      setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_creating) {
      return Scaffold(
        appBar: AppBar(title: const Text('Setup New File Vault')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Image.asset('data/Holf.png', width: 80, height: 80),
              const SizedBox(height: 16),
              if (_selectedVaultPath != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text('Path: $_selectedVaultPath', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── LEFT COLUMN: Configuration ──────────────────────────
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Vault Size Limit', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _selectedPresetLabel,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                          items: _presets.map((e) => DropdownMenuItem(value: e.key, child: Text(e.key))).toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedPresetLabel = val;
                              _customMode = (val == 'Custom');
                              if (!_customMode) {
                                final bytes = _presets.firstWhere((e) => e.key == val).value!;
                                _sliderValue = log(bytes) / log(10);
                              }
                            });
                          },
                        ),
                        if (_customMode) ...[
                          const SizedBox(height: 8),
                          Slider(
                            value: _sliderValue,
                            min: log(25  * 1024 * 1024) / log(10),
                            max: log(1000 * 1024 * 1024 * 1024) / log(10),
                            onChanged: (v) => setState(() => _sliderValue = v),
                          ),
                          Text(_formatBytes(_selectedMaxBytes), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                        const SizedBox(height: 8),
                        if (!_customMode)
                          Text(
                            'Limit: ${_formatBytes(_selectedMaxBytes)}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        const Divider(height: 32),
                        // ── Password fields ──
                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Master Password', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _confirmController,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'Confirm Password', border: OutlineInputBorder()),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48), // Padding between columns
                  // ── RIGHT COLUMN: Authentication ────────────────────────
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          color: Colors.white,
                          padding: const EdgeInsets.all(16.0),
                          child: QrImageView(data: _provisioningUri ?? '', version: QrVersions.auto, size: 200.0),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _totpController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Verify 6-Digit TOTP', border: OutlineInputBorder()),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _onCompleteSetup,
                            child: _isProcessing 
                                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator())
                                : const Text('Complete Vault Generation', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } // EOF _creating

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('data/Holf.png', width: 128, height: 128),
            const SizedBox(height: 32),
            const Text('Holf File Storage Manager', style: TextStyle(fontSize: 24)),
            const SizedBox(height: 48),
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Create New Storage Vault'),
              onPressed: _startCreation,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.folder_open),
              label: const Text('Open Existing .vault File'),
              onPressed: () {
                context.read<AppState>().pickAndOpenVault();
              },
            ),
          ],
        ),
      ),
    );
  }
}
