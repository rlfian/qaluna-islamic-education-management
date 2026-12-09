import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart' as crypto_pkg;
import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';
import '../data/database_helper.dart';

class BackupSyncService {
  static const List<String> _recoveryWordBank = [
    'amanah', 'berkah', 'cahaya', 'damai', 'dzikir', 'fajar',
    'fitrah', 'hafizh', 'hikmah', 'ikhlas', 'ilmu', 'iman',
    'infaq', 'iqro', 'jannah', 'kalam', 'khatam', 'lancar',
    'madrasah', 'makkah', 'masjid', 'mushaf', 'niat', 'nurani',
    'qaluna', 'qiraah', 'rahmat', 'rapor', 'sabda', 'sabar',
    'salam', 'santri', 'sholat', 'surah', 'syukur', 'tajwid',
    'taman', 'tasmi', 'taqwa', 'tilawah', 'ulama', 'ummah',
    'ustadz', 'wahyu', 'wakaf', 'wali', 'zakat', 'zamrud',
  ];

  /// Generates a human-friendly 12-word recovery key to write down in the physical TPQ logbook.
  static List<String> generate12WordRecoveryKey() {
    final rng = Random.secure();
    return List.generate(
      12,
      (_) => _recoveryWordBank[rng.nextInt(_recoveryWordBank.length)],
    );
  }

  static Future<SecretKey> _deriveAesKey(String passphrase, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 100000,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
  }

  /// Exports all 10 SQLite tables (excluding `.m4a` binary audio files) into an
  /// AES-256-GCM encrypted `.tpqbak` JSON envelope.
  static Future<String> exportEncryptedTpqBak(
    Database db, {
    required String passphrase,
  }) async {
    if (passphrase.trim().length < 6) {
      throw ArgumentError('Sandi cadangan minimal 6 karakter');
    }

    const tables = [
      'tpq_profile',
      'ustadz',
      'santri',
      'presensi_santri',
      'setoran_hafalan',
      'progres_surat',
      'tagihan_infaq',
      'jadwal_kelas',
      'sesi_kelas',
      'kas_tpq',
    ];

    final payloadData = <String, dynamic>{};
    for (final table in tables) {
      final rows = await db.query(table);
      payloadData[table] = rows;
    }

    final plainJson = jsonEncode({
      'app': 'QALUNA',
      'schema_version': DatabaseHelper.schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': payloadData,
    });

    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final nonce = List<int>.generate(12, (_) => rng.nextInt(256));
    final secretKey = await _deriveAesKey(passphrase, salt);

    final aesGcm = AesGcm.with256bits();
    final secretBox = await aesGcm.encrypt(
      utf8.encode(plainJson),
      secretKey: secretKey,
      nonce: nonce,
    );

    return jsonEncode({
      'format': 'tpqbak-v1',
      'schema_version': DatabaseHelper.schemaVersion,
      'kdf': 'PBKDF2-HMAC-SHA256-100000',
      'cipher': 'AES-256-GCM',
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'mac': base64Encode(secretBox.mac.bytes),
      'ciphertext': base64Encode(secretBox.cipherText),
    });
  }

  /// Decrypts and restores a `.tpqbak` envelope transactionally after validating
  /// passphrase/recovery key and schema_version.
  static Future<int> restoreEncryptedTpqBak(
    Database db, {
    required String bakJsonContent,
    required String passphrase,
  }) async {
    final outer = jsonDecode(bakJsonContent) as Map<String, dynamic>;
    if (outer['format'] != 'tpqbak-v1') {
      throw const FormatException('Format berkas .tpqbak tidak dikenali');
    }
    final schemaVersion = outer['schema_version'] as int? ?? 0;
    if (schemaVersion > DatabaseHelper.schemaVersion) {
      throw FormatException(
        'Versi skema cadangan ($schemaVersion) lebih baru dari aplikasi ini (${DatabaseHelper.schemaVersion})',
      );
    }

    final salt = base64Decode(outer['salt'] as String);
    final nonce = base64Decode(outer['nonce'] as String);
    final macBytes = base64Decode(outer['mac'] as String);
    final cipherText = base64Decode(outer['ciphertext'] as String);

    final secretKey = await _deriveAesKey(passphrase, salt);
    final aesGcm = AesGcm.with256bits();
    final clearBytes = await aesGcm.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
      secretKey: secretKey,
    );

    final inner = jsonDecode(utf8.decode(clearBytes)) as Map<String, dynamic>;
    final tables = inner['tables'] as Map<String, dynamic>;

    // Insert in FK-safe order, delete in reverse order
    const insertOrder = [
      'tpq_profile',
      'ustadz',
      'santri',
      'presensi_santri',
      'setoran_hafalan',
      'progres_surat',
      'tagihan_infaq',
      'jadwal_kelas',
      'sesi_kelas',
      'kas_tpq',
    ];

    var restoredRows = 0;
    await db.transaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF;');
      for (final table in insertOrder.reversed) {
        await txn.delete(table);
      }
      for (final table in insertOrder) {
        final rows = (tables[table] as List<dynamic>? ?? const []);
        for (final row in rows) {
          await txn.insert(table, Map<String, Object?>.from(row as Map));
          restoredRows++;
        }
      }
      await txn.execute('PRAGMA foreign_keys = ON;');
    });
    return restoredRows;
  }

  /// Exports `.tpqroster` JSON containing active santri & ustadz UUIDs for Mentor Sebaya offline use.
  static Future<String> exportTpqRoster(Database db) async {
    final profile = await db.query('tpq_profile', where: 'id = 1');
    final santri = await db.query('santri', where: 'is_active = 1');
    final ustadz = await db.query('ustadz', where: 'is_active = 1');
    return jsonEncode({
      'format': 'tpqroster-v1',
      'schema_version': DatabaseHelper.schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'nama_tpq': profile.isNotEmpty ? profile.first['nama_tpq'] : 'TPQ Digital',
      'ustadz': ustadz,
      'santri': santri,
    });
  }

  /// Imports `.tpqroster` into a mentor/companion device idempotently by `uuid`.
  static Future<({int ustadzCount, int santriCount})> importTpqRoster(
    Database db,
    String rosterJson,
  ) async {
    final map = jsonDecode(rosterJson) as Map<String, dynamic>;
    if (map['format'] != 'tpqroster-v1') {
      throw const FormatException('Format berkas .tpqroster tidak valid');
    }
    var uCount = 0;
    var sCount = 0;
    await db.transaction((txn) async {
      for (final rawU in (map['ustadz'] as List<dynamic>? ?? const [])) {
        final u = Map<String, Object?>.from(rawU as Map);
        u.remove('id');
        final existing = await txn.query(
          'ustadz',
          columns: ['id'],
          where: 'uuid = ?',
          whereArgs: [u['uuid']],
        );
        if (existing.isEmpty) {
          await txn.insert('ustadz', u);
        } else {
          await txn.update('ustadz', u, where: 'uuid = ?', whereArgs: [u['uuid']]);
        }
        uCount++;
      }
      for (final rawS in (map['santri'] as List<dynamic>? ?? const [])) {
        final s = Map<String, Object?>.from(rawS as Map);
        s.remove('id');
        // Avoid unique kode_unik_infaq collisions on secondary device
        s['kode_unik_infaq'] = null;
        final existing = await txn.query(
          'santri',
          columns: ['id'],
          where: 'uuid = ?',
          whereArgs: [s['uuid']],
        );
        if (existing.isEmpty) {
          await txn.insert('santri', s);
        } else {
          await txn.update('santri', s, where: 'uuid = ?', whereArgs: [s['uuid']]);
        }
        sCount++;
      }
    });
    return (ustadzCount: uCount, santriCount: sCount);
  }

  /// Exports DRAFT setoran entries with SHA-256 integrity checksum into `.tpqdraft`.
  static String buildTpqDraftEnvelope(List<Map<String, Object?>> draftPayloads) {
    final canonicalBody = jsonEncode(draftPayloads);
    final checksum = crypto_pkg.sha256.convert(utf8.encode(canonicalBody)).toString();
    return jsonEncode({
      'format': 'tpqdraft-v1',
      'schema_version': DatabaseHelper.schemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'checksum_sha256': checksum,
      'drafts': draftPayloads,
    });
  }

  /// Validates and parses `.tpqdraft` checksum.
  static List<Map<String, dynamic>> parseAndVerifyTpqDraft(String draftJson) {
    final map = jsonDecode(draftJson) as Map<String, dynamic>;
    if (map['format'] != 'tpqdraft-v1') {
      throw const FormatException('Format berkas .tpqdraft tidak valid');
    }
    final drafts = (map['drafts'] as List<dynamic>? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final expectedChecksum = map['checksum_sha256'] as String? ?? '';
    final actualChecksum =
        crypto_pkg.sha256.convert(utf8.encode(jsonEncode(drafts))).toString();
    if (expectedChecksum != actualChecksum) {
      throw const FormatException('Checksum integritas .tpqdraft tidak cocok (berkas rusak)');
    }
    return drafts;
  }
}
