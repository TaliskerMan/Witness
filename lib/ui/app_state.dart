import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:file_selector/file_selector.dart';

import '../core/storage/file_vault_manager.dart';
import '../core/crypto/crypto_service.dart';
import '../core/crypto/totp_service.dart';

enum VaultStatus { loading, uninitialized, setupComplete, locked, unlocked }

class AppState extends ChangeNotifier {
  VaultStatus _status = VaultStatus.uninitialized;
  VaultStatus get status => _status;

  late FileVaultManager vaultManager;
  final TotpService totpService = TotpService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  
  String? vaultPath;
  String? currentTotpSecret;
  String? recoveryKey;

  AppState() {
    vaultManager = FileVaultManager(CryptoService());
    _loadLastVault();
  }

  Future<void> _loadLastVault() async {
    _status = VaultStatus.loading;
    notifyListeners();
    vaultPath = await _secureStorage.read(key: 'last_vault_path');
    currentTotpSecret = await _secureStorage.read(key: 'totp_secret');

    if (vaultPath != null && vaultPath!.isNotEmpty) {
      _status = VaultStatus.locked;
    } else {
      _status = VaultStatus.uninitialized;
    }
    notifyListeners();
  }

  Future<void> pickAndOpenVault() async {
    const XTypeGroup typeGroup = XTypeGroup(
      label: 'Vault Files',
      extensions: <String>['vault'],
    );
    final XFile? file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
    
    if (file != null) {
      vaultPath = file.path;
      await _secureStorage.write(key: 'last_vault_path', value: vaultPath);
      _status = VaultStatus.locked;
      notifyListeners();
    }
  }

  Future<void> createVault(String path, String masterPassword, {int maxBytes = 100 * 1024 * 1024}) async {
    vaultPath = path;
    // Removed global UI loading unmount
    
    try {
      final crypto = CryptoService();
      final randomBytes = crypto.generateSalt(); // 16 bytes of secure entropy
      final secureHex = randomBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
      recoveryKey = "REC-$secureHex";
      
      await FileVaultManager.createVault(vaultPath!, masterPassword, recoveryKey!, crypto, maxBytes: maxBytes);
      
      if (currentTotpSecret != null) {
        await _secureStorage.write(key: 'totp_secret', value: currentTotpSecret);
      }
      await _secureStorage.write(key: 'last_vault_path', value: vaultPath);
      
      _status = VaultStatus.setupComplete;
      notifyListeners();
    } catch (e) {
      _status = VaultStatus.uninitialized;
      notifyListeners();
      rethrow;    
    }
  }

  void acknowledgeRecoveryKey() {
    _status = VaultStatus.locked;
    notifyListeners();
  }

  Future<bool> unlockVault(String secret, {bool isRecovery = false}) async {
    // Removed global UI loading unmount to preserve error snackbars
    try {
      final success = await vaultManager.unlockVault(vaultPath!, secret, isRecovery: isRecovery);
      if (success) {
        _status = VaultStatus.unlocked;
      } else {
        _status = VaultStatus.locked;
      }
      notifyListeners();
      return success;
    } catch (e) {
      _status = VaultStatus.locked;
      notifyListeners();
      return false;
    }
  }

  void lockVault() {
    vaultManager.lockVault();
    _status = VaultStatus.locked;
    notifyListeners();
  }

  Future<void> closeVault() async {
    lockVault();
    vaultPath = null;
    await _secureStorage.delete(key: 'last_vault_path');
    _status = VaultStatus.uninitialized;
    notifyListeners();
  }
}
