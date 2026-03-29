import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/storage/vault_manager.dart';
import '../core/crypto/crypto_service.dart';
import '../core/crypto/totp_service.dart';

enum VaultStatus { loading, uninitialized, locked, unlocked }

class AppState extends ChangeNotifier {
  VaultStatus _status = VaultStatus.loading;
  VaultStatus get status => _status;

  late VaultManager vaultManager;
  final TotpService totpService = TotpService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  
  String? vaultPath;
  List<int>? decryptedPayload;
  String? currentTotpSecret;

  AppState() {
    vaultManager = VaultManager(CryptoService());
    _init();
  }

  Future<void> _init() async {
    final dir = await getApplicationDocumentsDirectory();
    final holfDir = Directory('${dir.path}/Holf');
    if (!await holfDir.exists()) {
      await holfDir.create(recursive: true);
    }
    vaultPath = '${holfDir.path}/nordheim.vault';

    // Retrieve the persisted TOTP secret
    currentTotpSecret = await _secureStorage.read(key: 'totp_secret');

    final file = File(vaultPath!);
    if (await file.exists()) {
      _status = VaultStatus.locked;
    } else {
      _status = VaultStatus.uninitialized;
    }
    notifyListeners();
  }

  Future<void> createVault(String masterPassword) async {
    _status = VaultStatus.loading;
    notifyListeners();
    try {
      // Persist the setup TOTP secret permanently to local OS keychain
      if (currentTotpSecret != null) {
        await _secureStorage.write(key: 'totp_secret', value: currentTotpSecret);
      }

      await vaultManager.createVault(vaultPath!, masterPassword);
      _status = VaultStatus.locked;
    } catch (e) {
      _status = VaultStatus.uninitialized;
      rethrow;
    }
    notifyListeners();
  }

  Future<bool> unlockVault(String masterPassword, String totpCode, String secret) async {
    if (!totpService.validateCode(secret, totpCode)) {
      return false; // TOTP invalid
    }

    _status = VaultStatus.loading;
    notifyListeners();
    try {
      decryptedPayload = await vaultManager.unlockVault(vaultPath!, masterPassword);
      _status = VaultStatus.unlocked;
      notifyListeners();
      return true;
    } catch (e) {
      _status = VaultStatus.locked;
      notifyListeners();
      return false;
    }
  }

  void lockVault() {
    decryptedPayload = null;
    _status = VaultStatus.locked;
    notifyListeners();
  }
}
