import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cryptography/cryptography.dart';
import '../crypto/crypto_service.dart';

class FileVaultManager {
  final CryptoService _cryptoService;
  Database? _db;
  SecretKey? _masterKey;

  FileVaultManager(this._cryptoService);

  bool get isOpen => _db != null && _masterKey != null;

  static Future<void> createVault(
      String filePath, String masterPassword, String recoveryKey, CryptoService crypto) async {
    sqfliteFfiInit();
    final dbFactory = databaseFactoryFfi;
    
    // Ensure parent directory exists
    final file = File(filePath);
    if (!file.parent.existsSync()) {
      file.parent.createSync(recursive: true);
    }
    if (file.existsSync()) {
      throw Exception("Vault already exists: $filePath");
    }

    final db = await dbFactory.openDatabase(filePath);

    await db.execute('''
      CREATE TABLE vault_info (key TEXT PRIMARY KEY, value TEXT)
    ''');
    await db.execute('''
      CREATE TABLE nodes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER,
        name TEXT,
        is_folder INTEGER,
        size INTEGER,
        created_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE file_chunks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        file_id INTEGER,
        chunk_index INTEGER,
        nonce BLOB,
        mac BLOB,
        data BLOB
      )
    ''');

    // Initialize master password verifier
    final salt = crypto.generateSalt();
    final secretKey = await crypto.deriveKey(masterPassword, salt);
    final encryptedMagic = await crypto.encryptData("NRDVLT".codeUnits, secretKey);

    // Initialize recovery key verifier
    final recSalt = crypto.generateSalt();
    final recKey = await crypto.deriveKey(recoveryKey, recSalt);
    final encryptedRecMagic = await crypto.encryptData("NRDVLT".codeUnits, recKey);

    Future<void> saveMeta(String k, String v) => db.insert('vault_info', {'key': k, 'value': v});

    await saveMeta('salt', base64Encode(salt));
    await saveMeta('magic_nonce', base64Encode(encryptedMagic['nonce']));
    await saveMeta('magic_mac', base64Encode(encryptedMagic['mac']));
    await saveMeta('magic_cipher', base64Encode(encryptedMagic['cipherText']));

    await saveMeta('rec_salt', base64Encode(recSalt));
    await saveMeta('rec_nonce', base64Encode(encryptedRecMagic['nonce']));
    await saveMeta('rec_mac', base64Encode(encryptedRecMagic['mac']));
    await saveMeta('rec_cipher', base64Encode(encryptedRecMagic['cipherText']));

    await db.close();
  }

  Future<bool> unlockVault(String filePath, String secret, {bool isRecovery = false}) async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(filePath);
    
    Future<String?> getMeta(String k) async {
      final res = await db.query('vault_info', where: 'key = ?', whereArgs: [k]);
      if (res.isEmpty) return null;
      return res.first['value'] as String?;
    }

    try {
      final prefix = isRecovery ? 'rec_' : '';
      if (await getMeta('${prefix}salt') == null) {
        throw Exception("Invalid vault format.");
      }

      final salt = base64Decode((await getMeta('${prefix}salt'))!);
      final nonce = base64Decode((await getMeta('${prefix}nonce'))!);
      final mac = base64Decode((await getMeta('${prefix}mac'))!);
      final cipherText = base64Decode((await getMeta('${prefix}cipher'))!);

      final derivedKey = await _cryptoService.deriveKey(secret, salt);
      final decrypted = await _cryptoService.decryptData(cipherText, nonce, mac, derivedKey);
      
      final magic = String.fromCharCodes(decrypted);
      if (magic != "NRDVLT") {
        throw Exception("Vault corrupted.");
      }

      _masterKey = derivedKey;
      _db = db;
      return true;
    } catch (e) {
      await db.close();
      return false; // Authentication failed
    }
  }

  void lockVault() {
    _masterKey = null;
    _db?.close();
    _db = null;
  }

  Future<void> createFolder(String folderName, int parentId) async {
    if (!isOpen) throw Exception("Vault locked");
    final encryptedName = await _cryptoService.encryptData(utf8.encode(folderName), _masterKey!);
    
    await _db!.insert('nodes', {
      'parent_id': parentId,
      'name': base64Encode(encryptedName['nonce']) + ":" + base64Encode(encryptedName['mac']) + ":" + base64Encode(encryptedName['cipherText']),
      'is_folder': 1,
      'size': 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<Map<String, dynamic>>> listNodes(int parentId) async {
    if (!isOpen) throw Exception("Vault locked");
    final nodes = await _db!.query('nodes', where: 'parent_id = ?', whereArgs: [parentId]);
    
    List<Map<String, dynamic>> result = [];
    for (final node in nodes) {
      final parts = (node['name'] as String).split(':');
      final nonce = base64Decode(parts[0]);
      final mac = base64Decode(parts[1]);
      final cipherText = base64Decode(parts[2]);
      
      final decBytes = await _cryptoService.decryptData(cipherText, nonce, mac, _masterKey!);
      final plainName = utf8.decode(decBytes);
      
      result.add({
        'id': node['id'],
        'name': plainName,
        'is_folder': node['is_folder'] == 1,
        'size': node['size'],
        'created_at': node['created_at'],
      });
    }
    return result;
  }

  Future<void> addFile(String localPath, int parentId) async {
    if (!isOpen) throw Exception("Vault locked");
    
    final file = File(localPath);
    final fileName = file.uri.pathSegments.last;
    final size = await file.length();

    final encryptedName = await _cryptoService.encryptData(utf8.encode(fileName), _masterKey!);
    final nameStr = base64Encode(encryptedName['nonce']) + ":" + base64Encode(encryptedName['mac']) + ":" + base64Encode(encryptedName['cipherText']);

    final fileId = await _db!.insert('nodes', {
      'parent_id': parentId,
      'name': nameStr,
      'is_folder': 0,
      'size': size,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });

    final stream = file.openRead();
    int chunkIndex = 0;
    
    await for (final chunk in stream) {
      final encryptedChunk = await _cryptoService.encryptData(chunk, _masterKey!);
      await _db!.insert('file_chunks', {
        'file_id': fileId,
        'chunk_index': chunkIndex,
        'nonce': Uint8List.fromList(encryptedChunk['nonce']),
        'mac': Uint8List.fromList(encryptedChunk['mac']),
        'data': Uint8List.fromList(encryptedChunk['cipherText']),
      });
      chunkIndex++;
    }
  }

  Future<void> extractFile(int fileId, String outputDir) async {
    if (!isOpen) throw Exception("Vault locked");
    
    // Find node
    final res = await _db!.query('nodes', where: 'id = ?', whereArgs: [fileId]);
    if (res.isEmpty) throw Exception("File not found");
    final node = res.first;
    
    final parts = (node['name'] as String).split(':');
    final decBytes = await _cryptoService.decryptData(base64Decode(parts[2]), base64Decode(parts[0]), base64Decode(parts[1]), _masterKey!);
    final plainName = utf8.decode(decBytes);

    final outFile = File('$outputDir/$plainName');
    final sink = outFile.openWrite();

    final chunks = await _db!.query('file_chunks', where: 'file_id = ?', orderBy: 'chunk_index ASC', whereArgs: [fileId]);
    for (final chunk in chunks) {
      final plainChunk = await _cryptoService.decryptData(
        chunk['data'] as Uint8List,
        chunk['nonce'] as Uint8List,
        chunk['mac'] as Uint8List,
        _masterKey!
      );
      sink.add(plainChunk);
    }
    
    await sink.flush();
    await sink.close();
  }
}
