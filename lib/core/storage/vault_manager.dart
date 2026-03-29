import 'dart:io';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import '../crypto/crypto_service.dart';

class VaultManager {
  static const String magicBytes = "NRDVLT";
  static const int version = 1;

  final CryptoService _cryptoService;

  VaultManager(this._cryptoService);

  /// Creates a new vault file on disk
  Future<void> createVault(String filePath, String masterPassword) async {
    final file = File(filePath);
    if (await file.exists()) {
      throw Exception("Vault already exists at $filePath");
    }

    // 1. Generate salt and derive initial key
    final salt = _cryptoService.generateSalt();
    final secretKey = await _cryptoService.deriveKey(masterPassword, salt);

    // 2. Prepare empty payload
    final emptyPayload = <int>[]; // Placeholder for empty JSON/binary
    
    // 3. Encrypt payload
    final encrypted = await _cryptoService.encryptData(emptyPayload, secretKey);
    final cipherText = encrypted['cipherText'] as List<int>;
    final nonce = encrypted['nonce'] as List<int>;
    final mac = encrypted['mac'] as List<int>;

    // 4. Construct file
    // Header format:
    // [6 bytes Magic] [1 byte Version] [1 byte 2FA Flag]
    // [16 bytes Salt for Argon2id]
    // [12 bytes Nonce for AES-GCM]
    // [16 bytes MAC]
    // [N bytes CipherText]

    final out = BytesBuilder();
    out.add(magicBytes.codeUnits); // 6 bytes
    out.addByte(version);          // 1 byte
    out.addByte(0);                // 1 byte (2FA disabled by default)
    out.add(salt);                 // 16 bytes
    out.add(nonce);                // 12 bytes
    out.add(mac);                  // 16 bytes
    out.add(cipherText);           // Encrypted body

    await file.writeAsBytes(out.toBytes());
  }

  /// Attempts to unlock the vault. Returns the decrypted payload if successful.
  Future<List<int>> unlockVault(String filePath, String masterPassword) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception("Vault not found at $filePath");
    }

    final bytes = await file.readAsBytes();
    
    // Verify Magic Bytes
    final fileMagic = String.fromCharCodes(bytes.sublist(0, 6));
    if (fileMagic != magicBytes) {
      throw Exception("Invalid vault format. Magic bytes mismatch.");
    }

    final v = bytes[6];
    if (v != version) {
      throw Exception("Unsupported vault version: $v");
    }

    // final twoFaEnabled = bytes[7] == 1;
    // Note: If 2FA is enabled, we'd need another step here, simplified for initial build

    final salt = bytes.sublist(8, 24);
    final nonce = bytes.sublist(24, 36);
    final mac = bytes.sublist(36, 52);
    final cipherText = bytes.sublist(52);

    // Derive key
    final secretKey = await _cryptoService.deriveKey(masterPassword, salt);

    // Decrypt
    try {
      final decrypted = await _cryptoService.decryptData(
        cipherText,
        nonce,
        mac,
        secretKey,
      );
      return decrypted;
    } on SecretBoxAuthenticationError {
      throw Exception("Invalid Master Password or corrupted data.");
    }
  }
}
