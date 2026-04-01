import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:file_selector/file_selector.dart';

import '../core/storage/file_vault_manager.dart';
import '../core/crypto/crypto_service.dart';
import '../core/crypto/totp_service.dart';

enum VaultStatus { loading, uninitialized, locked, unlocked }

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

  Future<void> pickAndCreateVault(String masterPassword) async {
    final savePath = await getSaveLocation(suggestedName: 'my_storage.vault');
    if (savePath == null) return;
    
    vaultPath = savePath.path;
    _status = VaultStatus.loading;
    notifyListeners();
    
    try {
      final crypto = CryptoService();
      final rSaltStr = crypto.generateSalt().sublist(0, 4).join('');
      recoveryKey = "REC-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).toUpperCase()}-$rSaltStr";
      
      await FileVaultManager.createVault(vaultPath!, masterPassword, recoveryKey!, crypto);
      
      if (currentTotpSecret != null) {
        await _secureStorage.write(key: 'totp_secret', value: currentTotpSecret);
      }
      await _secureStorage.write(key: 'last_vault_path', value: vaultPath);
      
      _status = VaultStatus.locked;
      notifyListeners();
    } catch (e) {
      _status = VaultStatus.uninitialized;
      notifyListeners();
      rethrow;    
    }
  }

  Future<bool> unlockVault(String secret, {bool isRecovery = false}) async {
    _status = VaultStatus.loading;
    notifyListeners();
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
