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
  bool _useRecoveryKey = false;

  void _onUnlock() async {
    final state = context.read<AppState>();
    
    if (!_useRecoveryKey) {
      if (state.currentTotpSecret == null) {
        _showError("Failed to retrieve TOTP secret from OS Keychain. Use Recovery Key.");
        return;
      }
      if (!state.totpService.validateCode(state.currentTotpSecret!, _totpController.text)) {
        _showError("Invalid TOTP Code.");
        return;
      }
      
      final success = await state.unlockVault(_passwordController.text);
      if (!success) _showError("Unlock failed. Check Master Password.");
    } else {
      final success = await state.unlockVault(_passwordController.text, isRecovery: true);
      if (!success) _showError("Unlock failed. Check Recovery Key.");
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
                  obscureText: !_useRecoveryKey,
                  decoration: InputDecoration(
                    labelText: _useRecoveryKey ? 'Emergency Recovery Key' : 'Master Password', 
                    border: const OutlineInputBorder(),
                  ),
                ),
                
                if (!_useRecoveryKey) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _totpController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '6-Digit TOTP', border: OutlineInputBorder()),
                    onSubmitted: (_) => _onUnlock(),
                  ),
                ],
                
                const SizedBox(height: 24),
                Row(
                  children: [
                    Checkbox(
                      value: _useRecoveryKey,
                      onChanged: (val) {
                        setState(() => _useRecoveryKey = val ?? false);
                      },
                    ),
                    const Text('Use Recovery Key'),
                  ],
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
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    context.read<AppState>().closeVault();
                  },
                  child: const Text('Close Vault & Return'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
