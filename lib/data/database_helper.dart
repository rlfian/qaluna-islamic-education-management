import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const int schemaVersion = 2;
  static const String dbFileName = 'qaluna_tpq.db';

  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, dbFileName);
    _db = await openDatabase(
      dbPath,
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: (db, version) async {
        await createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _safeAddColumn(db, 'tpq_profile', 'kode_tpq TEXT');
          await _safeAddColumn(
            db,
            'progres_surat',
            'ayat_tercapai INTEGER NOT NULL DEFAULT 0',
          );
          await _safeAddColumn(
            db,
            'progres_surat',
            'jumlah_ayat INTEGER NOT NULL DEFAULT 0',
          );
          await _safeAddColumn(db, 'progres_surat', 'ayat_rentang TEXT');
        }
      },
    );
    return _db!;
  }

  /// Opens an isolated database instance (e.g., inMemoryDatabasePath for tests).
  static Future<Database> openTestDatabase(DatabaseFactory factory) async {
    return factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
        onCreate: (db, version) async {
          await createSchema(db);
        },
      ),
    );
  }

  static Future<void> _safeAddColumn(
    Database db,
    String table,
    String columnDef,
  ) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef;');
    } catch (_) {}
  }

  static Future<void> createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE tpq_profile (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        kode_tpq TEXT,
        nama_tpq TEXT NOT NULL,
        nama_kepala_tpq TEXT,
        ttd_image_path TEXT,
        alamat TEXT,
        metode_bacaan_default TEXT NOT NULL DEFAULT 'IQRO',
        nominal_infaq_default INTEGER NOT NULL DEFAULT 0,
        qris_mode TEXT NOT NULL DEFAULT 'STATIS',
        qris_static_payload TEXT,
        qris_image_path TEXT,
        template_wa_setoran TEXT,
        template_wa_infaq TEXT,
        audio_retention_days INTEGER NOT NULL DEFAULT 30,
        app_lock_enabled INTEGER NOT NULL DEFAULT 0,
        rapor_apps_script_url TEXT,
        rapor_api_secret TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE ustadz (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT UNIQUE NOT NULL,
        nama TEXT NOT NULL,
        no_wa TEXT,
        spesialisasi TEXT,
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');

    await db.execute('''
      CREATE TABLE santri (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT UNIQUE NOT NULL,
        nama TEXT NOT NULL,
        nama_wali TEXT NOT NULL,
        no_wa_wali TEXT,
        level_bacaan TEXT NOT NULL,
        nilai_tajwid_terakhir TEXT NOT NULL DEFAULT 'B+',
        catatan_rapor TEXT,
        kode_akses_rapor TEXT UNIQUE NOT NULL,
        pin_rapor TEXT,
        status_infaq TEXT NOT NULL DEFAULT 'REGULER',
        nominal_infaq_khusus INTEGER,
        kode_unik_infaq INTEGER UNIQUE,
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');

    await db.execute('''
      CREATE TABLE presensi_santri (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        santri_id INTEGER NOT NULL REFERENCES santri(id),
        tanggal TEXT NOT NULL,
        status TEXT NOT NULL,
        keterangan TEXT,
        UNIQUE(santri_id, tanggal)
      );
    ''');

    await db.execute('''
      CREATE TABLE setoran_hafalan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_uuid TEXT UNIQUE NOT NULL,
        santri_id INTEGER NOT NULL REFERENCES santri(id),
        ustadz_id INTEGER REFERENCES ustadz(id),
        tanggal_waktu TEXT NOT NULL,
        metode_bacaan TEXT NOT NULL,
        nomor_surat INTEGER,
        surat_atau_jilid TEXT NOT NULL,
        ayat_mulai INTEGER,
        ayat_selesai INTEGER,
        ayat_atau_halaman TEXT NOT NULL,
        is_lulus_tasmi INTEGER NOT NULL DEFAULT 0,
        nilai_kelancaran TEXT NOT NULL,
        nilai_tajwid TEXT NOT NULL,
        catatan_ustadz TEXT,
        audio_path TEXT,
        status_verifikasi TEXT NOT NULL DEFAULT 'VERIFIED',
        pencatat_nama TEXT NOT NULL,
        wa_terkirim INTEGER NOT NULL DEFAULT 0
      );
    ''');

    await db.execute('''
      CREATE TABLE progres_surat (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        santri_id INTEGER NOT NULL REFERENCES santri(id),
        nomor_surat INTEGER NOT NULL,
        nama_surat TEXT NOT NULL,
        status_hafalan TEXT NOT NULL DEFAULT 'BELUM',
        ayat_tercapai INTEGER NOT NULL DEFAULT 0,
        jumlah_ayat INTEGER NOT NULL DEFAULT 0,
        ayat_rentang TEXT,
        tanggal_lulus TEXT,
        terakhir_disetor TEXT,
        interval_hari INTEGER NOT NULL DEFAULT 3,
        jumlah_lulus_murajaah INTEGER NOT NULL DEFAULT 0,
        jadwal_murajaah_berikutnya TEXT,
        UNIQUE(santri_id, nomor_surat)
      );
    ''');

    await db.execute('''
      CREATE TABLE tagihan_infaq (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        santri_id INTEGER NOT NULL REFERENCES santri(id),
        periode_bulan TEXT NOT NULL,
        nominal_pokok INTEGER NOT NULL,
        nominal_qris_unik INTEGER NOT NULL,
        grup_bayar_kode INTEGER,
        status_pembayaran TEXT NOT NULL DEFAULT 'BELUM_DIKIRIM',
        metode_bayar TEXT,
        tanggal_lunas TEXT,
        catatan_pembayaran TEXT,
        UNIQUE(santri_id, periode_bulan)
      );
    ''');

    await db.execute('''
      CREATE TABLE jadwal_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        hari_ke INTEGER NOT NULL,
        jam_mulai TEXT NOT NULL,
        jam_selesai TEXT NOT NULL,
        nama_kelas TEXT NOT NULL,
        ruangan TEXT NOT NULL,
        ustadz_utama_id INTEGER NOT NULL REFERENCES ustadz(id),
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');

    await db.execute('''
      CREATE TABLE sesi_kelas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        jadwal_id INTEGER NOT NULL REFERENCES jadwal_kelas(id),
        tanggal TEXT NOT NULL,
        status_kehadiran_ustadz TEXT NOT NULL DEFAULT 'HADIR',
        ustadz_pengganti_id INTEGER REFERENCES ustadz(id),
        catatan TEXT,
        UNIQUE(jadwal_id, tanggal)
      );
    ''');

    await db.execute('''
      CREATE TABLE kas_tpq (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        jenis TEXT NOT NULL,
        kategori TEXT NOT NULL,
        nominal INTEGER NOT NULL,
        keterangan TEXT,
        tagihan_infaq_id INTEGER REFERENCES tagihan_infaq(id) ON DELETE CASCADE,
        created_at TEXT NOT NULL
      );
    ''');

    // 9 Performance Indices (PRD 5.2)
    await db.execute('CREATE INDEX idx_santri_uuid ON santri(uuid);');
    await db.execute('CREATE INDEX idx_santri_wa ON santri(no_wa_wali);');
    await db.execute('CREATE INDEX idx_ustadz_uuid ON ustadz(uuid);');
    await db.execute(
      'CREATE INDEX idx_setoran_santri_tgl ON setoran_hafalan(santri_id, tanggal_waktu);',
    );
    await db.execute(
      'CREATE INDEX idx_setoran_verifikasi ON setoran_hafalan(status_verifikasi);',
    );
    await db.execute(
      'CREATE INDEX idx_presensi_tgl ON presensi_santri(tanggal);',
    );
    await db.execute(
      'CREATE INDEX idx_tagihan_periode ON tagihan_infaq(periode_bulan, status_pembayaran);',
    );
    await db.execute(
      'CREATE INDEX idx_progres_murajaah ON progres_surat(jadwal_murajaah_berikutnya, status_hafalan);',
    );
    await db.execute('CREATE INDEX idx_kas_tgl ON kas_tpq(tanggal, jenis);');
  }
}
