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
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _totpController = TextEditingController();

  String? _totpSecret;
  String? _provisioningUri;

  @override
  void initState() {
    super.initState();
    // Generate TOTP secret on init
    final state = context.read<AppState>();
    _totpSecret = state.totpService.generateSecret();
    state.currentTotpSecret = _totpSecret;

    _provisioningUri = state.totpService.getProvisioningUri('VaultUser', _totpSecret!);
  }

  void _onCompleteSetup() async {
    if (_passwordController.text.isEmpty) {
      _showError("Password cannot be empty.");
      return;
    }
    if (_passwordController.text != _confirmController.text) {
      _showError("Passwords do not match.");
      return;
    }
    if (_totpController.text.isEmpty) {
      _showError("Please enter the 6-digit TOTP code to verify.");
      return;
    }

    final state = context.read<AppState>();
    final isValid = state.totpService.validateCode(_totpSecret!, _totpController.text);
    if (!isValid) {
      _showError("Invalid TOTP code. Please try again.");
      return;
    }

    try {
      await state.createVault(_passwordController.text);
    } catch (e) {
      _showError(e.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup Vault')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Image.asset('data/Holf.png', width: 80, height: 80),
            const SizedBox(height: 24),
            const Text(
              '1. Master Password',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 32),
            const Text(
              '2. Scan 2FA QR Code',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16.0),
              child: QrImageView(
                data: _provisioningUri ?? '',
                version: QrVersions.auto,
                size: 200.0,
              ),
            ),
            const SizedBox(height: 12),
            Text('Secret Code: $_totpSecret', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),
            const Text(
              '3. Verify TOTP',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _totpController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '6-Digit Code', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _onCompleteSetup,
                child: const Text('Complete Setup'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
