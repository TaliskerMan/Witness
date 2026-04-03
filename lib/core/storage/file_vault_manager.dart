import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cryptography/cryptography.dart';
import '../crypto/crypto_service.dart';
import '../logging/logging_service.dart'; // Rule 017: Implementing centralized logging (Rule_014)

/// Thrown when an ingest operation would exceed the vault's configured size limit.
class VaultCapacityException implements Exception {
  final String message;
  const VaultCapacityException(this.message);
  @override
  String toString() => 'VaultCapacityException: $message';
}

class FileVaultManager {
  final CryptoService _cryptoService;
  Database? _db;
  SecretKey? _masterKey; // This now holds the actual DEK.

  FileVaultManager(this._cryptoService);

  bool get isOpen => _db != null && _masterKey != null;

  static Future<void> createVault(
      String filePath, String masterPassword, String recoveryKey, CryptoService crypto,
      {int maxBytes = 100 * 1024 * 1024}) async {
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

    final db = await dbFactory.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        onConfigure: (db) async {
          await db.execute('PRAGMA temp_store = MEMORY');
          await db.execute('PRAGMA journal_mode = MEMORY');
        }
      ),
    );

    await db.execute('''
      CREATE TABLE vault_info (key TEXT PRIMARY KEY, value TEXT)
    ''');
    await db.execute('''
      CREATE TABLE nodes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER,
        is_folder INTEGER,
        payload TEXT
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

    // Generate DEK
    final dek = await crypto.generateDataEncryptionKey();
    final dekBytes = await dek.extractBytes();

    // Master KEK Wrap
    final salt = crypto.generateSalt();
    final masterKek = await crypto.deriveKey(masterPassword, salt);
    final dekWrappedMaster = await crypto.encryptData(dekBytes, masterKek);

    // Recovery KEK Wrap
    final recSalt = crypto.generateSalt();
    final recKek = await crypto.deriveKey(recoveryKey, recSalt);
    final dekWrappedRec = await crypto.encryptData(dekBytes, recKek);

    Future<void> saveMeta(String k, String v) => db.insert('vault_info', {'key': k, 'value': v});

    await saveMeta('salt', base64Encode(salt));
    await saveMeta('dek_nonce', base64Encode(dekWrappedMaster['nonce']));
    await saveMeta('dek_mac', base64Encode(dekWrappedMaster['mac']));
    await saveMeta('dek_cipher', base64Encode(dekWrappedMaster['cipherText']));

    await saveMeta('rec_salt', base64Encode(recSalt));
    await saveMeta('rec_dek_nonce', base64Encode(dekWrappedRec['nonce']));
    await saveMeta('rec_dek_mac', base64Encode(dekWrappedRec['mac']));
    await saveMeta('rec_dek_cipher', base64Encode(dekWrappedRec['cipherText']));
    
    await saveMeta('max_size_bytes', maxBytes.toString());
    await saveMeta('total_used_bytes', '0');

    await db.close();
  }

  Future<bool> unlockVault(String filePath, String secret, {bool isRecovery = false}) async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        onConfigure: (db) async {
          await db.execute('PRAGMA temp_store = MEMORY');
          await db.execute('PRAGMA journal_mode = MEMORY');
        }
      ),
    );
    
    Future<String?> getMeta(String k) async {
      final res = await db.query('vault_info', where: 'key = ?', whereArgs: [k]);
      if (res.isEmpty) return null;
      return res.first['value'] as String?;
    }

    try {
      final prefix = isRecovery ? 'rec_' : '';
      if (await getMeta('${prefix}salt') == null) throw Exception("Invalid vault format.");

      final salt = base64Decode((await getMeta('${prefix}salt'))!);
      final nonce = base64Decode((await getMeta('${prefix}dek_nonce'))!);
      final mac = base64Decode((await getMeta('${prefix}dek_mac'))!);
      final cipherText = base64Decode((await getMeta('${prefix}dek_cipher'))!);

      final kek = await _cryptoService.deriveKey(secret, salt);
      final dekBytes = await _cryptoService.decryptData(cipherText, nonce, mac, kek);
      
      _masterKey = SecretKey(dekBytes);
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

  Future<int> usedBytes() async {
    if (!isOpen) return 0;
    final res = await _db!.query('vault_info', where: 'key = ?', whereArgs: ['total_used_bytes']);
    if (res.isEmpty) return 0;
    return int.tryParse(res.first['value'] as String? ?? '') ?? 0;
  }

  Future<int?> maxBytes() async {
    if (!isOpen) return null;
    final res = await _db!.query('vault_info', where: 'key = ?', whereArgs: ['max_size_bytes']);
    if (res.isEmpty) return null;
    return int.tryParse(res.first['value'] as String? ?? '');
  }

  Future<void> createFolder(String folderName, int parentId) async {
    if (!isOpen) throw Exception("Vault locked");
    
    final payloadMap = {
      'n': folderName,
      's': 0,
      'c': DateTime.now().millisecondsSinceEpoch,
    };
    final encrypted = await _cryptoService.encryptData(utf8.encode(jsonEncode(payloadMap)), _masterKey!);
    
    await _db!.insert('nodes', {
      'parent_id': parentId,
      'is_folder': 1,
      'payload': base64Encode(encrypted['nonce']) + ":" + base64Encode(encrypted['mac']) + ":" + base64Encode(encrypted['cipherText']),
    });
  }

  Future<List<Map<String, dynamic>>> listNodes(int parentId) async {
    if (!isOpen) throw Exception("Vault locked");
    final nodes = await _db!.query('nodes', where: 'parent_id = ?', whereArgs: [parentId]);
    
    List<Map<String, dynamic>> result = [];
    for (final node in nodes) {
      final parts = (node['payload'] as String).split(':');
      final nonce = base64Decode(parts[0]);
      final mac = base64Decode(parts[1]);
      final cipherText = base64Decode(parts[2]);
      
      final decBytes = await _cryptoService.decryptData(cipherText, nonce, mac, _masterKey!);
      final map = jsonDecode(utf8.decode(decBytes)) as Map;
      
      result.add({
        'id': node['id'],
        'name': map['n'],
        'is_folder': node['is_folder'] == 1,
        'size': map['s'],
        'created_at': map['c'],
      });
    }
    return result;
  }

  Future<void> addFile(String localPath, int parentId) async {
    if (!isOpen) throw Exception("Vault locked");
    
    final file = File(localPath);
    final fileName = file.uri.pathSegments.last;
    final size = await file.length();

    // Enforce vault size limit
    final limit = await maxBytes();
    final currentUsed = await usedBytes();
    if (limit != null) {
      if (currentUsed + size > limit) {
        final usedMB = (currentUsed / (1024 * 1024)).toStringAsFixed(1);
        final fileMB = (size / (1024 * 1024)).toStringAsFixed(1);
        final limitMB = (limit / (1024 * 1024)).toStringAsFixed(1);
        throw VaultCapacityException(
          'Adding "$fileName" ($fileMB MB) would exceed the vault limit of $limitMB MB. Currently used: $usedMB MB.');
      }
    }

    final payloadMap = {
      'n': fileName,
      's': size,
      'c': DateTime.now().millisecondsSinceEpoch,
    };
    final encrypted = await _cryptoService.encryptData(utf8.encode(jsonEncode(payloadMap)), _masterKey!);
    final payloadStr = base64Encode(encrypted['nonce']) + ":" + base64Encode(encrypted['mac']) + ":" + base64Encode(encrypted['cipherText']);

    // Rule 017: Swapping tiny DB writes for transactional 2MB chunk buffering. Prevents DB/RAM blowout.
    // Rule 014: Logging ingest times dynamically
    final watch = Stopwatch()..start();
    final stream = file.openRead();
    final builder = BytesBuilder();
    int chunkIndex = 0;
    const maxChunkSize = 2 * 1024 * 1024; // 2MB

    await _db!.transaction((txn) async {
      final fileId = await txn.insert('nodes', {
        'parent_id': parentId,
        'is_folder': 0,
        'payload': payloadStr,
      });

      Future<void> flushBuilder() async {
        if (builder.isEmpty) return;
        final aadBytes = utf8.encode('$fileId:$chunkIndex');
        final encryptedChunk = await _cryptoService.encryptData(builder.takeBytes(), _masterKey!, aad: aadBytes);
        await txn.insert('file_chunks', {
          'file_id': fileId,
          'chunk_index': chunkIndex,
          'nonce': Uint8List.fromList(encryptedChunk['nonce']),
          'mac': Uint8List.fromList(encryptedChunk['mac']),
          'data': Uint8List.fromList(encryptedChunk['cipherText']),
        });
        chunkIndex++;
      }

      await for (final chunk in stream) {
        builder.add(chunk);
        if (builder.length >= maxChunkSize) {
          await flushBuilder();
        }
      }
      await flushBuilder(); 

      // Update aggregate usage perfectly preventing metadata leaks
      await txn.update('vault_info', {'value': (currentUsed + size).toString()}, where: 'key = ?', whereArgs: ['total_used_bytes']);
    });
    
    LoggingService().info("Vault AddFile: Secure entity ingested in ${watch.elapsedMilliseconds}ms");
  }

  Future<void> extractFile(int fileId, String outputDir) async {
    if (!isOpen) throw Exception("Vault locked");
    
    final res = await _db!.query('nodes', where: 'id = ?', whereArgs: [fileId]);
    if (res.isEmpty) throw Exception("File not found");
    final node = res.first;
    
    final parts = (node['payload'] as String).split(':');
    final decBytes = await _cryptoService.decryptData(base64Decode(parts[2]), base64Decode(parts[0]), base64Decode(parts[1]), _masterKey!);
    final map = jsonDecode(utf8.decode(decBytes)) as Map;
    final plainName = map['n'] as String;

    final cleanName = p.basename(plainName); // Mitigates directory traversal
    final outFile = File('$outputDir/$cleanName');
    final sink = outFile.openWrite();

    final watch = Stopwatch()..start();
    
    int offset = 0;
    const limit = 5; 

    while (true) {
      final chunks = await _db!.query('file_chunks', where: 'file_id = ?', orderBy: 'chunk_index ASC', limit: limit, offset: offset, whereArgs: [fileId]);
      if (chunks.isEmpty) break;

      for (final chunk in chunks) {
        final currentIdx = chunk['chunk_index'] as int;
        final aadBytes = utf8.encode('$fileId:$currentIdx');
        final plainChunk = await _cryptoService.decryptData(
          chunk['data'] as Uint8List,
          chunk['nonce'] as Uint8List,
          chunk['mac'] as Uint8List,
          _masterKey!,
          aad: aadBytes,
        );
        sink.add(plainChunk);
      }
      
      offset += limit;
      await sink.flush();
    }
    
    await sink.close();
    LoggingService().info("Vault ExtractFile: Secure entity reconstructed to disk in ${watch.elapsedMilliseconds}ms");
  }
}

