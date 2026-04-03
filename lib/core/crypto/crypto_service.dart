import 'dart:math';
import 'package:cryptography/cryptography.dart';

class CryptoService {
  static const int _saltLength = 16;
  static const int _nonceLength = 12;

  final AesGcm _aesGcm = AesGcm.with256bits();

  /// Derives a 256-bit key using Argon2id
  Future<SecretKey> deriveKey(String password, List<int> salt) async {
    final kdf = Argon2id(
      memory: 65536,
      iterations: 3,
      parallelism: 4,
      hashLength: 32,
    );
    
    return await kdf.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
  }

  /// Encrypts data using AES-256-GCM
  Future<Map<String, dynamic>> encryptData(List<int> plainText, SecretKey key, {List<int>? aad}) async {
    final nonce = List<int>.generate(_nonceLength, (i) => Random.secure().nextInt(256));

    final secretBox = await _aesGcm.encrypt(
      plainText,
      secretKey: key,
      nonce: nonce,
      aad: aad ?? const <int>[],
    );

    return {
      'cipherText': secretBox.cipherText,
      'nonce': secretBox.nonce,
      'mac': secretBox.mac.bytes, // 16 bytes MAC
    };
  }

  /// Decrypts data using AES-256-GCM
  Future<List<int>> decryptData(
    List<int> cipherText,
    List<int> nonce,
    List<int> mac,
    SecretKey key, {
    List<int>? aad,
  }) async {
    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(mac),
    );

    return await _aesGcm.decrypt(
      secretBox,
      secretKey: key,
      aad: aad ?? const <int>[],
    );
  }

  /// Generates a random salt for Argon2id
  List<int> generateSalt() {
    return List<int>.generate(_saltLength, (i) => Random.secure().nextInt(256));
  }

  /// Generates a highly secure Data Encryption Key (DEK)
  Future<SecretKey> generateDataEncryptionKey() async {
    return await _aesGcm.newSecretKey();
  }
}
