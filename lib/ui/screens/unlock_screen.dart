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
  final _recoveryController = TextEditingController();
  bool _isLoading = false;

  void _onUnlockPassword() async {
    if (_isLoading) return;
    final state = context.read<AppState>();
    
    if (state.currentTotpSecret == null) {
      _showError("Keychain Error: Failed to retrieve your TOTP secret from macOS. You must use the 'Emergency Recovery' tab to restore access.");
      return;
    }
    if (!state.totpService.validateCode(state.currentTotpSecret!, _totpController.text)) {
      _showError("Invalid TOTP. Please check your Authenticator app.");
      return;
    }
    
    setState(() => _isLoading = true);
    final success = await state.unlockVault(_passwordController.text);
    if (!mounted) return;
    setState(() => _isLoading = false);
    
    if (!success) _showError("Unlock failed. Check your Master Password.");
  }

  void _onUnlockRecovery() async {
    if (_isLoading) return;
    final state = context.read<AppState>();
    
    setState(() => _isLoading = true);
    final success = await state.unlockVault(_recoveryController.text, isRecovery: true);
    if (!mounted) return;
    setState(() => _isLoading = false);
    
    if (!success) _showError("Unlock failed. Check your Emergency Recovery Key.");
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
      backgroundColor: Colors.redAccent,
      duration: const Duration(seconds: 4),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: DefaultTabController(
              length: 2,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('data/Holf.png', width: 80, height: 80),
                  const SizedBox(height: 32),
                  const Text('Vault Locked', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  const TabBar(
                    tabs: [
                      Tab(text: "Standard Unlock"),
                      Tab(text: "Emergency Recovery"),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 250,
                    child: TabBarView(
                      children: [
                        // Standard Unlock Tab
                        Column(
                          children: [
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
                              onSubmitted: (_) => _onUnlockPassword(),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _onUnlockPassword,
                                child: _isLoading 
                                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator())
                                  : const Text('Unlock Vault', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ]
                        ),
                        // Emergency Recovery Tab
                        Column(
                          children: [
                            const Text("Use your high-entropy Recovery Key to fully bypass the Master Password and TOTP protection.", style: TextStyle(color: Colors.grey)),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _recoveryController,
                              obscureText: true,
                              decoration: const InputDecoration(labelText: 'Recovery Key (REC-...)', border: OutlineInputBorder()),
                              onSubmitted: (_) => _onUnlockRecovery(),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                                onPressed: _isLoading ? null : _onUnlockRecovery,
                                child: _isLoading 
                                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
                                  : const Text('Recover Vault', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        )
                      ],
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
      ),
    );
  }
}
