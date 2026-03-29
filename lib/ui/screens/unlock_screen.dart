import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _passwordController = TextEditingController();
  final _totpController = TextEditingController();

  void _onUnlock() async {
    final state = context.read<AppState>();
    
    // Fallback: If currentTotpSecret was not persisted, we can't fully validate TOTP realistically in this skeleton without secure storage.
    // For scaffolding, we check the in-memory or throw an error.
    if (state.currentTotpSecret == null) {
      _showError("TOTP Secret lost. Secure storage implementation missing in scaffold.");
      return;
    }

    final success = await state.unlockVault(
      _passwordController.text,
      _totpController.text,
      state.currentTotpSecret!,
    );

    if (!success) {
      _showError("Unlock failed. Check password and TOTP code.");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('data/Holf.png', width: 80, height: 80),
                const SizedBox(height: 32),
                const Text('Vault Locked', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 32),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Master Password', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _totpController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '6-Digit TOTP', border: OutlineInputBorder()),
                  onSubmitted: (_) => _onUnlock(),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _onUnlock,
                    child: const Text('Unlock'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
