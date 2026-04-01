import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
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

  void _startCreation() {
    final state = context.read<AppState>();
    _totpSecret = state.totpService.generateSecret();
    state.currentTotpSecret = _totpSecret;
    _provisioningUri = state.totpService.getProvisioningUri('ExternalVault', _totpSecret!);
    setState(() => _creating = true);
  }

  void _onCompleteSetup() async {
    if (_passwordController.text.isEmpty || _passwordController.text != _confirmController.text) {
      _showError("Passwords invalid.");
      return;
    }
    
    final state = context.read<AppState>();
    if (!state.totpService.validateCode(_totpSecret!, _totpController.text)) {
      _showError("Invalid TOTP.");
      return;
    }

    try {
      await state.pickAndCreateVault(_passwordController.text);
      
      // Show Recovery Key Dialog
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text("Emergency Recovery Key"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Save this securely. It circumvents TOTP & Master Password:"),
              const SizedBox(height: 16),
              SelectableText(
                state.recoveryKey ?? '',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.redAccent),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                // State automatically routes to locked/unlocked based on status
              },
              child: const Text("I have saved this safely"),
            ),
          ],
        ),
      );

    } catch (e) {
      _showError(e.toString());
      setState(() => _creating = false);
    }
  }

  void _showError(String message) {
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
              const SizedBox(height: 24),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16.0),
                child: QrImageView(data: _provisioningUri ?? '', version: QrVersions.auto, size: 200.0),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _totpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Verify 6-Digit TOTP', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _onCompleteSetup,
                child: const Text('Generate Vault & Select Save Location'),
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
