import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../data/surah_lookup.dart';
import 'murajaah_service.dart';
import 'qris_service.dart';
import 'wa_service.dart';

class DashboardKpi {
  final int santriHadir;
  final int totalSantriAktif;
  final bool isHariLiburTpq;
  final int setoranHariIni;
  final int draftMenunggu;
  final int infaqLunas;
  final int infaqTotal;
  final int kelasKosong;
  final List<Map<String, Object?>> kelasKosongList;

  const DashboardKpi({
    required this.santriHadir,
    required this.totalSantriAktif,
    required this.isHariLiburTpq,
    required this.setoranHariIni,
    required this.draftMenunggu,
    required this.infaqLunas,
    required this.infaqTotal,
    required this.kelasKosong,
    required this.kelasKosongList,
  });
}

class TpqRepository {
  final Database db;
  static const _uuid = Uuid();
  static void Function(TpqRepository repo)? onCloudSync;

  TpqRepository(this.db);

  void _notifyCloudSync() => onCloudSync?.call(this);

  static String todayYmd([DateTime? now]) {
    final dt = now ?? DateTime.now();
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  static String currentMonthYm([DateTime? now]) {
    final dt = now ?? DateTime.now();
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}';
  }

  static String generateSecureToken([int length = 20]) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random.secure();
    return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  // ==================== PROFILE ====================

  Future<Map<String, Object?>?> getProfile() async {
    final rows = await db.query('tpq_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return null;
    if (!Platform.isIOS) return rows.first;
    final docs = (await getApplicationDocumentsDirectory()).path;
    return {
      ...rows.first,
      for (final key in const ['ttd_image_path', 'qris_image_path'])
        key: rebaseAppFile(rows.first[key] as String?, docs),
    };
  }

  /// iOS moves the app folder on every update, so a stored absolute path goes
  /// stale; the file itself is still in the current documents folder.
  static String? rebaseAppFile(String? stored, String documentsDir) =>
      stored == null || stored.isEmpty ? stored : p.join(documentsDir, p.basename(stored));

  Future<void> upsertProfile({
    String? kodeTpq,
    required String namaTpq,
    String? namaKepalaTpq,
    String? ttdImagePath,
    String? alamat,
    String? metodeBacaanDefault,
    int? nominalInfaqDefault,
    String? qrisMode,
    String? qrisStaticPayload,
    String? qrisImagePath,
    String? templateWaSetoran,
    String? templateWaInfaq,
    int? audioRetentionDays,
    bool? appLockEnabled,
    String? raporAppsScriptUrl,
    String? raporApiSecret,
  }) async {
    final existing = await getProfile();
    final resolvedKode = (kodeTpq != null && kodeTpq.trim().isNotEmpty)
        ? kodeTpq.trim().toUpperCase()
        : ((existing?['kode_tpq'] as String?) ??
            'QAL-${generateSecureToken(4).toUpperCase()}');
    await db.insert(
      'tpq_profile',
      {
        'id': 1,
        'kode_tpq': resolvedKode,
        'nama_tpq': namaTpq.trim(),
        // Omitted fields keep their saved value.
        'nama_kepala_tpq': namaKepalaTpq?.trim() ?? existing?['nama_kepala_tpq'],
        'ttd_image_path': ttdImagePath ?? existing?['ttd_image_path'],
        'alamat': alamat?.trim() ?? existing?['alamat'],
        'metode_bacaan_default': metodeBacaanDefault ?? existing?['metode_bacaan_default'] ?? 'IQRO',
        'nominal_infaq_default': nominalInfaqDefault ?? existing?['nominal_infaq_default'] ?? 0,
        'qris_mode': qrisMode ?? existing?['qris_mode'] ?? 'STATIS',
        'qris_static_payload': qrisStaticPayload?.trim() ?? existing?['qris_static_payload'],
        'qris_image_path': qrisImagePath ?? existing?['qris_image_path'],
        'template_wa_setoran': templateWaSetoran ?? existing?['template_wa_setoran'],
        'template_wa_infaq': templateWaInfaq ?? existing?['template_wa_infaq'],
        'audio_retention_days': audioRetentionDays ?? existing?['audio_retention_days'] ?? 30,
        'app_lock_enabled':
            appLockEnabled == null ? (existing?['app_lock_enabled'] ?? 0) : (appLockEnabled ? 1 : 0),
        'rapor_apps_script_url': raporAppsScriptUrl?.trim() ?? existing?['rapor_apps_script_url'],
        'rapor_api_secret': raporApiSecret?.trim() ?? existing?['rapor_api_secret'],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _notifyCloudSync();
  }

  // ==================== DASHBOARD KPI ====================

  Future<DashboardKpi> getDashboardKpi({DateTime? date}) async {
    final targetDate = date ?? DateTime.now();
    final ymd = todayYmd(targetDate);
    final ym = currentMonthYm(targetDate);
    final hariIso = targetDate.weekday;

    final santriCountRows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM santri WHERE is_active = 1',
    );
    final totalSantriAktif = Sqflite.firstIntValue(santriCountRows) ?? 0;

    final hadirRows = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM presensi_santri WHERE tanggal = ? AND status = 'HADIR'",
      [ymd],
    );
    final santriHadir = Sqflite.firstIntValue(hadirRows) ?? 0;

    final setoranRows = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM setoran_hafalan WHERE tanggal_waktu LIKE ? AND status_verifikasi = 'VERIFIED'",
      ['$ymd%'],
    );
    final setoranHariIni = Sqflite.firstIntValue(setoranRows) ?? 0;

    final draftRows = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM setoran_hafalan WHERE status_verifikasi = 'DRAFT'",
    );
    final draftMenunggu = Sqflite.firstIntValue(draftRows) ?? 0;

    final infaqTotalRows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM tagihan_infaq WHERE periode_bulan = ?',
      [ym],
    );
    final infaqTotal = Sqflite.firstIntValue(infaqTotalRows) ?? 0;

    final infaqLunasRows = await db.rawQuery(
      "SELECT COUNT(*) AS c FROM tagihan_infaq WHERE periode_bulan = ? AND status_pembayaran = 'LUNAS'",
      [ym],
    );
    final infaqLunas = Sqflite.firstIntValue(infaqLunasRows) ?? 0;

    // Schedule & Global Holiday check
    final jadwalHariIni = await db.rawQuery(
      '''
      SELECT j.*, u.nama AS nama_ustadz
      FROM jadwal_kelas j
      JOIN ustadz u ON u.id = j.ustadz_utama_id
      WHERE j.hari_ke = ? AND j.is_active = 1
      ORDER BY j.jam_mulai ASC
      ''',
      [hariIso],
    );
    final sesiHariIni = await db.query(
      'sesi_kelas',
      where: 'tanggal = ?',
      whereArgs: [ymd],
    );
    final sesiByJadwal = {
      for (final s in sesiHariIni) s['jadwal_id'] as int: s,
    };

    var isLibur = false;
    if (jadwalHariIni.isNotEmpty &&
        sesiHariIni.isNotEmpty &&
        jadwalHariIni.every(
          (j) => sesiByJadwal[j['id'] as int]?['status_kehadiran_ustadz'] == 'LIBUR',
        )) {
      isLibur = true;
    } else if (jadwalHariIni.isEmpty &&
        sesiHariIni.any((s) => s['status_kehadiran_ustadz'] == 'LIBUR')) {
      isLibur = true;
    }

    final kelasKosongList = <Map<String, Object?>>[];
    if (!isLibur) {
      for (final j in jadwalHariIni) {
        final s = sesiByJadwal[j['id'] as int];
        if (s != null &&
            s['status_kehadiran_ustadz'] == 'IZIN' &&
            s['ustadz_pengganti_id'] == null) {
          kelasKosongList.add({...j, 'sesi_id': s['id'], 'catatan': s['catatan']});
        }
      }
    }

    return DashboardKpi(
      santriHadir: santriHadir,
      totalSantriAktif: totalSantriAktif,
      isHariLiburTpq: isLibur,
      setoranHariIni: setoranHariIni,
      draftMenunggu: draftMenunggu,
      infaqLunas: infaqLunas,
      infaqTotal: infaqTotal,
      kelasKosong: kelasKosongList.length,
      kelasKosongList: kelasKosongList,
    );
  }

  // ==================== USTADZ & SANTRI ====================

  Future<List<Map<String, Object?>>> listUstadz({bool activeOnly = true}) {
    return db.query(
      'ustadz',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'nama ASC',
    );
  }

  Future<int> saveUstadz({
    int? id,
    required String nama,
    String? noWa,
    String? spesialisasi,
    bool isActive = true,
  }) async {
    final normalizedWa = WaService.normalizeWaNumber(noWa);
    if (id == null) {
      final newId = await db.insert('ustadz', {
        'uuid': _uuid.v4(),
        'nama': nama.trim(),
        'no_wa': normalizedWa,
        'spesialisasi': spesialisasi?.trim(),
        'is_active': isActive ? 1 : 0,
      });
      _notifyCloudSync();
      return newId;
    }
    await db.update(
      'ustadz',
      {
        'nama': nama.trim(),
        'no_wa': normalizedWa,
        'spesialisasi': spesialisasi?.trim(),
        'is_active': isActive ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    _notifyCloudSync();
    return id;
  }

  Future<List<Map<String, Object?>>> listSantri({bool activeOnly = true}) {
    return db.query(
      'santri',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'nama ASC',
    );
  }

  Future<int?> _allocateNextUniqueInfaqCode(DatabaseExecutor txn) async {
    final rows = await txn.rawQuery(
      'SELECT kode_unik_infaq FROM santri WHERE kode_unik_infaq IS NOT NULL',
    );
    final used = rows.map((r) => r['kode_unik_infaq'] as int).toSet();
    for (var code = 1; code <= 999; code++) {
      if (!used.contains(code)) return code;
    }
    return null;
  }

  Future<int> saveSantri({
    int? id,
    required String nama,
    required String namaWali,
    String? noWaWali,
    required String levelBacaan,
    String statusInfaq = 'REGULER',
    int? nominalInfaqKhusus,
    String? pinRapor,
    bool isActive = true,
  }) async {
    final normalizedWa = WaService.normalizeWaNumber(noWaWali);
    final result = await db.transaction((txn) async {
      int? kodeUnik;
      if (isActive && statusInfaq != 'BEBAS_INFAQ') {
        if (id != null) {
          final existing = await txn.query(
            'santri',
            columns: ['kode_unik_infaq'],
            where: 'id = ?',
            whereArgs: [id],
          );
          if (existing.isNotEmpty) {
            kodeUnik = existing.first['kode_unik_infaq'] as int?;
          }
        }
        kodeUnik ??= await _allocateNextUniqueInfaqCode(txn);
      } else {
        kodeUnik = null; // Release unique code when BEBAS_INFAQ or inactive (FR-05)
      }

      if (id == null) {
        return txn.insert('santri', {
          'uuid': _uuid.v4(),
          'nama': nama.trim(),
          'nama_wali': namaWali.trim(),
          'no_wa_wali': normalizedWa,
          'level_bacaan': levelBacaan.trim(),
          'nilai_tajwid_terakhir': 'B+',
          'kode_akses_rapor': generateSecureToken(20),
          'pin_rapor': pinRapor?.trim(),
          'status_infaq': statusInfaq,
          'nominal_infaq_khusus': statusInfaq == 'SUBSIDI' ? nominalInfaqKhusus : null,
          'kode_unik_infaq': kodeUnik,
          'is_active': isActive ? 1 : 0,
        });
      }

      await txn.update(
        'santri',
        {
          'nama': nama.trim(),
          'nama_wali': namaWali.trim(),
          'no_wa_wali': normalizedWa,
          'level_bacaan': levelBacaan.trim(),
          'pin_rapor': pinRapor?.trim(),
          'status_infaq': statusInfaq,
          'nominal_infaq_khusus': statusInfaq == 'SUBSIDI' ? nominalInfaqKhusus : null,
          'kode_unik_infaq': kodeUnik,
          'is_active': isActive ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    });
    _notifyCloudSync();
    return result;
  }

  Future<void> deactivateSantri(int santriId) async {
    await db.update(
      'santri',
      {'is_active': 0, 'kode_unik_infaq': null},
      where: 'id = ?',
      whereArgs: [santriId],
    );
  }

  Future<String> rotateRaporToken(int santriId) async {
    final token = generateSecureToken(20);
    await db.update(
      'santri',
      {'kode_akses_rapor': token},
      where: 'id = ?',
      whereArgs: [santriId],
    );
    return token;
  }

  /// Imports the rows of a student list (Excel or CSV) with duplicate detection
  /// and WA `628...` normalization (FR-15).
  ///
  /// Columns follow the headings when there are any; otherwise the order is
  /// nama, nama wali, nomor WA, jilid, status infaq.
  Future<({int imported, int skippedDuplicates})> importSantri(List<List<String>> rows) async {
    final kepala = rows.take(10).toList().indexWhere(
        (r) => r.any((k) => RegExp(r'^nama([ _]?(santri|anak|lengkap|siswa))?$', caseSensitive: false).hasMatch(k)));
    int cari(String pola, int bawaan) =>
        kepala < 0 ? bawaan : rows[kepala].indexWhere((k) => RegExp(pola, caseSensitive: false).hasMatch(k));
    final iNama = cari(r'^nama([ _]?(santri|anak|lengkap|siswa))?$', 0);
    final iWali = cari(r'^(nama[ _]?)?(wali|orang ?tua|ortu|ayah|ibu)\b(?!.*(wa|hp|telp|nomor))', 1);
    final iWa = cari(r'\b(wa|whatsapp|hp|telp|telepon|handphone)\b|no_wa', 2);
    final iLevel = cari('jilid|level|bacaan', 3);
    final iStatus = cari('infaq|status', 4);

    final existing = await listSantri(activeOnly: false);
    final existingKeys = existing
        .map((s) => '${(s['nama'] as String).toLowerCase()}|${s['no_wa_wali'] ?? ''}')
        .toSet();

    var imported = 0;
    var skipped = 0;

    for (final r in rows.skip(kepala + 1)) {
      String isi(int i) => i >= 0 && i < r.length ? r[i].trim() : '';
      final nama = isi(iNama);
      if (nama.isEmpty) continue;

      final namaWali = isi(iWali).isEmpty ? 'Wali $nama' : isi(iWali);
      final noWa = WaService.normalizeWaNumber(isi(iWa));
      final level = switch (RegExp(r'^(?:jilid\s*)?([1-6])$', caseSensitive: false).firstMatch(isi(iLevel))?[1]) {
        final n? => 'Iqro Jilid $n',
        _ => isi(iLevel).isEmpty ? 'Iqro Jilid 1' : isi(iLevel),
      };
      final rawStatus = isi(iStatus).toUpperCase();
      final statusInfaq = switch (rawStatus) {
        'SUBSIDI' => 'SUBSIDI',
        'BEBAS' || 'BEBAS INFAQ' || 'BEBAS_INFAQ' || 'GRATIS' => 'BEBAS_INFAQ',
        _ => 'REGULER',
      };

      final key = '${nama.toLowerCase()}|${noWa ?? ''}';
      if (existingKeys.contains(key)) {
        skipped++;
        continue;
      }
      existingKeys.add(key);
      await saveSantri(
        nama: nama,
        namaWali: namaWali,
        noWaWali: noWa,
        levelBacaan: level,
        statusInfaq: statusInfaq,
      );
      imported++;
    }
    return (imported: imported, skippedDuplicates: skipped);
  }

  // ==================== SETORAN, AUTO-PREFILL & RECOMPUTE ====================

  Future<Map<String, Object?>?> getAutoPrefillForSantri(int santriId) async {
    final rows = await db.query(
      'setoran_hafalan',
      where: "santri_id = ? AND status_verifikasi = 'VERIFIED'",
      whereArgs: [santriId],
      orderBy: 'tanggal_waktu DESC, id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final last = rows.first;
    final prevEnd = last['ayat_selesai'] as int?;
    final nextStart = prevEnd != null ? prevEnd + 1 : 1;
    return {
      'metode_bacaan': last['metode_bacaan'],
      'nomor_surat': last['nomor_surat'],
      'surat_atau_jilid': last['surat_atau_jilid'],
      'ayat_mulai': nextStart,
      'ayat_selesai': nextStart + 4,
      'nilai_tajwid': last['nilai_tajwid'],
    };
  }

  Future<List<Map<String, Object?>>> listSetoran({
    int? santriId,
    String? statusVerifikasi,
    int limit = 100,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];
    if (santriId != null) {
      whereParts.add('sh.santri_id = ?');
      args.add(santriId);
    }
    if (statusVerifikasi != null) {
      whereParts.add('sh.status_verifikasi = ?');
      args.add(statusVerifikasi);
    }
    final whereSql = whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    return db.rawQuery('''
      SELECT sh.*, s.nama AS nama_santri, s.nama_wali, s.no_wa_wali, s.kode_akses_rapor
      FROM setoran_hafalan sh
      JOIN santri s ON s.id = sh.santri_id
      $whereSql
      ORDER BY sh.tanggal_waktu DESC, sh.id DESC
      LIMIT ?
    ''', [...args, limit]);
  }

  Future<int> recordSetoran({
    required int santriId,
    int? ustadzId,
    required String metodeBacaan,
    int? nomorSurat,
    required String suratAtauJilid,
    int? ayatMulai,
    int? ayatSelesai,
    required String ayatAtauHalaman,
    bool isLulusTasmi = false,
    required String nilaiKelancaran,
    required String nilaiTajwid,
    String? catatanUstadz,
    String? audioPath,
    String statusVerifikasi = 'VERIFIED',
    required String pencatatNama,
    DateTime? timestamp,
  }) async {
    final dt = timestamp ?? DateTime.now();
    final iso = dt.toIso8601String();
    final ymd = todayYmd(dt);

    final id = await db.transaction((txn) async {
      final setoranId = await txn.insert('setoran_hafalan', {
        'sync_uuid': _uuid.v4(),
        'santri_id': santriId,
        'ustadz_id': ustadzId,
        'tanggal_waktu': iso,
        'metode_bacaan': metodeBacaan,
        'nomor_surat': nomorSurat,
        'surat_atau_jilid': suratAtauJilid.trim(),
        'ayat_mulai': ayatMulai,
        'ayat_selesai': ayatSelesai,
        'ayat_atau_halaman': ayatAtauHalaman.trim(),
        'is_lulus_tasmi': isLulusTasmi ? 1 : 0,
        'nilai_kelancaran': nilaiKelancaran,
        'nilai_tajwid': nilaiTajwid,
        'catatan_ustadz': catatanUstadz?.trim(),
        'audio_path': audioPath,
        'status_verifikasi': statusVerifikasi,
        'pencatat_nama': pencatatNama.trim(),
        'wa_terkirim': 0,
      });

      if (statusVerifikasi == 'VERIFIED') {
        await txn.insert(
          'presensi_santri',
          {
            'santri_id': santriId,
            'tanggal': ymd,
            'status': 'HADIR',
            'keterangan': 'Auto-presensi setoran',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      await recomputeSantriState(txn, santriId);
      return setoranId;
    });
    _notifyCloudSync();
    return id;
  }

  Future<void> updateSetoran({
    required int setoranId,
    required String metodeBacaan,
    int? nomorSurat,
    required String suratAtauJilid,
    int? ayatMulai,
    int? ayatSelesai,
    required String ayatAtauHalaman,
    required bool isLulusTasmi,
    required String nilaiKelancaran,
    required String nilaiTajwid,
    String? catatanUstadz,
  }) async {
    await db.transaction((txn) async {
      final rows = await txn.query(
        'setoran_hafalan',
        columns: ['santri_id'],
        where: 'id = ?',
        whereArgs: [setoranId],
      );
      if (rows.isEmpty) return;
      final santriId = rows.first['santri_id'] as int;

      await txn.update(
        'setoran_hafalan',
        {
          'metode_bacaan': metodeBacaan,
          'nomor_surat': nomorSurat,
          'surat_atau_jilid': suratAtauJilid.trim(),
          'ayat_mulai': ayatMulai,
          'ayat_selesai': ayatSelesai,
          'ayat_atau_halaman': ayatAtauHalaman.trim(),
          'is_lulus_tasmi': isLulusTasmi ? 1 : 0,
          'nilai_kelancaran': nilaiKelancaran,
          'nilai_tajwid': nilaiTajwid,
          'catatan_ustadz': catatanUstadz?.trim(),
        },
        where: 'id = ?',
        whereArgs: [setoranId],
      );

      await recomputeSantriState(txn, santriId);
    });
  }

  Future<void> deleteSetoran(int setoranId) async {
    await db.transaction((txn) async {
      final rows = await txn.query(
        'setoran_hafalan',
        columns: ['santri_id'],
        where: 'id = ?',
        whereArgs: [setoranId],
      );
      if (rows.isEmpty) return;
      final santriId = rows.first['santri_id'] as int;
      await txn.delete('setoran_hafalan', where: 'id = ?', whereArgs: [setoranId]);
      await recomputeSantriState(txn, santriId);
    });
  }

  Future<void> verifyDraftSetoran(
    int setoranId, {
    required bool approve,
    int? ustadzId,
  }) async {
    await db.transaction((txn) async {
      final rows = await txn.query(
        'setoran_hafalan',
        where: 'id = ?',
        whereArgs: [setoranId],
      );
      if (rows.isEmpty) return;
      final row = rows.first;
      final santriId = row['santri_id'] as int;
      final newStatus = approve ? 'VERIFIED' : 'REJECTED';

      await txn.update(
        'setoran_hafalan',
        {
          'status_verifikasi': newStatus,
          if (ustadzId != null) 'ustadz_id': ustadzId,
        },
        where: 'id = ?',
        whereArgs: [setoranId],
      );

      if (approve) {
        final ymd = (row['tanggal_waktu'] as String).substring(0, 10);
        await txn.insert(
          'presensi_santri',
          {
            'santri_id': santriId,
            'tanggal': ymd,
            'status': 'HADIR',
            'keterangan': 'Auto-presensi verifikasi mentor',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      await recomputeSantriState(txn, santriId);
    });
  }

  Future<void> markWaTerkirim(int setoranId) async {
    await db.update(
      'setoran_hafalan',
      {'wa_terkirim': 1},
      where: 'id = ?',
      whereArgs: [setoranId],
    );
  }

  /// Deterministically recomputes `progres_surat` and `santri.nilai_tajwid_terakhir`
  /// from remaining `VERIFIED` setoran rows (FR-01).
  /// `TADARUS_ALQURAN` is intentionally excluded from `progres_surat`.
  Future<void> recomputeSantriState(DatabaseExecutor txn, int santriId) async {
    await txn.delete('progres_surat', where: 'santri_id = ?', whereArgs: [santriId]);

    final verified = await txn.query(
      'setoran_hafalan',
      where: "santri_id = ? AND status_verifikasi = 'VERIFIED'",
      whereArgs: [santriId],
      orderBy: 'tanggal_waktu ASC, id ASC',
    );

    if (verified.isEmpty) {
      await txn.update(
        'santri',
        {'nilai_tajwid_terakhir': 'B+'},
        where: 'id = ?',
        whereArgs: [santriId],
      );
      return;
    }

    final latestTajwid = verified.last['nilai_tajwid'] as String? ?? 'B+';
    await txn.update(
      'santri',
      {'nilai_tajwid_terakhir': latestTajwid},
      where: 'id = ?',
      whereArgs: [santriId],
    );

    // Track per-surah state across chronological verified TAHFIDZ_BARU / MURAJAAH
    final Map<int, _SurahProgressAcc> accMap = {};
    for (final row in verified) {
      final metode = row['metode_bacaan'] as String;
      if (!KurikulumMateri.isQuranHafalan(metode)) continue;
      final nomor = row['nomor_surat'] as int?;
      if (nomor == null || nomor < 1 || nomor > 114) continue;
      final meta = SurahLookup.byNomor(nomor);
      if (meta == null) continue;

      final ymd = (row['tanggal_waktu'] as String).substring(0, 10);
      final isTasmi = (row['is_lulus_tasmi'] as int? ?? 0) == 1;
      final kelancaran = row['nilai_kelancaran'] as String;
      final aMulai = (row['ayat_mulai'] as int?) ?? 1;
      final aSelesai = (row['ayat_selesai'] as int?) ?? aMulai;

      final acc = accMap.putIfAbsent(nomor, () => _SurahProgressAcc(meta));
      acc.terakhirDisetor = ymd;

      if (kelancaran != 'ULANG') {
        final start = aMulai.clamp(1, meta.jumlahAyat);
        final end = aSelesai.clamp(start, meta.jumlahAyat);
        for (var ay = start; ay <= end; ay++) {
          acc.coveredAyat.add(ay);
        }
        if (end > acc.maxAyatSelesai) {
          acc.maxAyatSelesai = end;
        }
      }

      if (metode == 'TAHFIDZ_BARU') {
        if (isTasmi) {
          acc.statusHafalan = 'LULUS_TASMI';
          acc.tanggalLulus ??= ymd;
          for (var ay = 1; ay <= meta.jumlahAyat; ay++) {
            acc.coveredAyat.add(ay);
          }
          acc.maxAyatSelesai = meta.jumlahAyat;
          acc.intervalHari = MurajaahService.nextIntervalDays(
            acc.jumlahLulusMurajaah,
            passed: kelancaran != 'ULANG',
          );
          acc.jadwalMurajaahBerikutnya = MurajaahService.computeNextDueDateIso(
            ymd,
            acc.intervalHari,
          );
        } else if (acc.statusHafalan == 'BELUM') {
          acc.statusHafalan = 'PROSES';
        }
      } else if (metode == 'MURAJAAH') {
        if (kelancaran == 'ULANG') {
          acc.jumlahLulusMurajaah = 0;
          acc.intervalHari = 3;
        } else {
          acc.jumlahLulusMurajaah += 1;
          acc.intervalHari = MurajaahService.nextIntervalDays(
            acc.jumlahLulusMurajaah,
            passed: true,
          );
        }
        if (isTasmi && acc.statusHafalan != 'LULUS_TASMI') {
          acc.statusHafalan = 'LULUS_TASMI';
          acc.tanggalLulus ??= ymd;
          for (var ay = 1; ay <= meta.jumlahAyat; ay++) {
            acc.coveredAyat.add(ay);
          }
          acc.maxAyatSelesai = meta.jumlahAyat;
        }
        if (acc.statusHafalan == 'LULUS_TASMI') {
          acc.jadwalMurajaahBerikutnya = MurajaahService.computeNextDueDateIso(
            ymd,
            acc.intervalHari,
          );
        }
      }
    }

    for (final entry in accMap.entries) {
      final acc = entry.value;
      final achieved = acc.statusHafalan == 'LULUS_TASMI'
          ? acc.meta.jumlahAyat
          : acc.coveredAyat.length.clamp(0, acc.meta.jumlahAyat);
      final rentang = acc.statusHafalan == 'LULUS_TASMI'
          ? 'Tuntas ${acc.meta.jumlahAyat}/${acc.meta.jumlahAyat} ayat'
          : 'Ayat 1-${acc.maxAyatSelesai} ($achieved/${acc.meta.jumlahAyat} ayat)';
      await txn.insert('progres_surat', {
        'santri_id': santriId,
        'nomor_surat': acc.meta.nomor,
        'nama_surat': acc.meta.nama,
        'status_hafalan': acc.statusHafalan,
        'ayat_tercapai': achieved,
        'jumlah_ayat': acc.meta.jumlahAyat,
        'ayat_rentang': rentang,
        'tanggal_lulus': acc.tanggalLulus,
        'terakhir_disetor': acc.terakhirDisetor,
        'interval_hari': acc.intervalHari,
        'jumlah_lulus_murajaah': acc.jumlahLulusMurajaah,
        'jadwal_murajaah_berikutnya': acc.jadwalMurajaahBerikutnya,
      });
    }
  }

  Future<List<Map<String, Object?>>> listProgresSurat(int santriId) {
    return db.query(
      'progres_surat',
      where: 'santri_id = ?',
      whereArgs: [santriId],
      orderBy: 'nomor_surat ASC',
    );
  }

  Future<List<Map<String, Object?>>> listWajibMurajaahHariIni({DateTime? today}) async {
    final ymd = todayYmd(today);
    return db.rawQuery('''
      SELECT ps.*, s.nama AS nama_santri, s.level_bacaan
      FROM progres_surat ps
      JOIN santri s ON s.id = ps.santri_id
      WHERE s.is_active = 1
        AND ps.status_hafalan = 'LULUS_TASMI'
        AND ps.jadwal_murajaah_berikutnya IS NOT NULL
        AND ps.jadwal_murajaah_berikutnya <= ?
      ORDER BY ps.jadwal_murajaah_berikutnya ASC, s.nama ASC
    ''', [ymd]);
  }

  // ==================== PRESENSI BATCH ====================

  Future<Map<int, String>> getPresensiByTanggal(String tanggalYmd) async {
    final rows = await db.query(
      'presensi_santri',
      where: 'tanggal = ?',
      whereArgs: [tanggalYmd],
    );
    return {for (final r in rows) r['santri_id'] as int: r['status'] as String};
  }

  /// Status per date (yyyy-MM-dd) for one santri, both ends included.
  Future<Map<String, String>> getPresensiSantri(int santriId, String dariYmd, String sampaiYmd) async {
    final rows = await db.query(
      'presensi_santri',
      where: 'santri_id = ? AND tanggal BETWEEN ? AND ?',
      whereArgs: [santriId, dariYmd, sampaiYmd],
    );
    return {for (final r in rows) r['tanggal'] as String: r['status'] as String};
  }

  /// The newest verified setoran of every santri that has one.
  Future<Map<int, Map<String, Object?>>> latestSetoranBySantri() async {
    final rows = await db.rawQuery('''
      SELECT sh.* FROM setoran_hafalan sh
      WHERE sh.id = (
        SELECT x.id FROM setoran_hafalan x
        WHERE x.santri_id = sh.santri_id AND x.status_verifikasi = 'VERIFIED'
        ORDER BY x.tanggal_waktu DESC, x.id DESC LIMIT 1
      )
    ''');
    return {for (final r in rows) r['santri_id'] as int: r};
  }

  Future<void> saveBatchPresensi(
    String tanggalYmd,
    Map<int, String> statusBySantriId,
  ) async {
    await db.transaction((txn) async {
      for (final entry in statusBySantriId.entries) {
        await txn.insert(
          'presensi_santri',
          {
            'santri_id': entry.key,
            'tanggal': tanggalYmd,
            'status': entry.value,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // ==================== INFAQ, GABUNGAN KELUARGA & KAS TPQ ====================

  /// Generates monthly bills (`REGULER` / `SUBSIDI`, skips `BEBAS_INFAQ`) with
  /// sibling combined billing code (`grup_bayar_kode`) for shared `no_wa_wali`.
  Future<int> generateTagihanBulanan(String periodeBulan) async {
    final profile = await getProfile();
    final nominalDefault = (profile?['nominal_infaq_default'] as int?) ?? 0;
    final santriAktif = await db.query(
      'santri',
      where: "is_active = 1 AND status_infaq != 'BEBAS_INFAQ'",
      orderBy: 'id ASC',
    );

    // Group by normalized no_wa_wali to assign grup_bayar_kode to siblings (>1 child)
    final waGroups = <String, List<Map<String, Object?>>>{};
    for (final s in santriAktif) {
      final wa = s['no_wa_wali'] as String?;
      if (wa != null && wa.isNotEmpty) {
        waGroups.putIfAbsent(wa, () => []).add(s);
      }
    }
    final groupKodeBySantriId = <int, int?>{};
    for (final group in waGroups.values) {
      if (group.length > 1) {
        final repKode = group.first['kode_unik_infaq'] as int?;
        for (final member in group) {
          groupKodeBySantriId[member['id'] as int] = repKode;
        }
      }
    }

    var created = 0;
    await db.transaction((txn) async {
      for (final s in santriAktif) {
        final santriId = s['id'] as int;
        final statusInfaq = s['status_infaq'] as String;
        final pokok = statusInfaq == 'SUBSIDI'
            ? ((s['nominal_infaq_khusus'] as int?) ?? nominalDefault)
            : nominalDefault;
        final kodeUnik = (s['kode_unik_infaq'] as int?) ?? 0;
        final nominalUnik = pokok + kodeUnik;

        final existing = await txn.query(
          'tagihan_infaq',
          columns: ['id'],
          where: 'santri_id = ? AND periode_bulan = ?',
          whereArgs: [santriId, periodeBulan],
        );
        if (existing.isNotEmpty) continue;

        await txn.insert('tagihan_infaq', {
          'santri_id': santriId,
          'periode_bulan': periodeBulan,
          'nominal_pokok': pokok,
          'nominal_qris_unik': nominalUnik,
          'grup_bayar_kode': groupKodeBySantriId[santriId],
          'status_pembayaran': 'BELUM_DIKIRIM',
        });
        created++;
      }
    });
    _notifyCloudSync();
    return created;
  }

  /// Generates advance monthly bills ("Bayar Di Muka") for a specific santri.
  Future<int> generateBayarDiMuka(int santriId, List<String> months) async {
    final profile = await getProfile();
    final nominalDefault = (profile?['nominal_infaq_default'] as int?) ?? 0;
    final rows = await db.query('santri', where: 'id = ?', whereArgs: [santriId]);
    if (rows.isEmpty) return 0;
    final s = rows.first;
    if (s['status_infaq'] == 'BEBAS_INFAQ') return 0;

    final pokok = s['status_infaq'] == 'SUBSIDI'
        ? ((s['nominal_infaq_khusus'] as int?) ?? nominalDefault)
        : nominalDefault;
    final kodeUnik = (s['kode_unik_infaq'] as int?) ?? 0;

    var created = 0;
    for (final ym in months) {
      final existing = await db.query(
        'tagihan_infaq',
        columns: ['id'],
        where: 'santri_id = ? AND periode_bulan = ?',
        whereArgs: [santriId, ym],
      );
      if (existing.isNotEmpty) continue;
      await db.insert('tagihan_infaq', {
        'santri_id': santriId,
        'periode_bulan': ym,
        'nominal_pokok': pokok,
        'nominal_qris_unik': pokok + kodeUnik,
        'status_pembayaran': 'BELUM_DIKIRIM',
      });
      created++;
    }
    return created;
  }

  Future<List<Map<String, Object?>>> listTagihan({
    String? periodeBulan,
    bool onlyUnpaid = false,
    String? queryDigit,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];
    if (periodeBulan != null) {
      whereParts.add('t.periode_bulan = ?');
      args.add(periodeBulan);
    }
    if (onlyUnpaid) {
      whereParts.add("t.status_pembayaran != 'LUNAS'");
    }
    if (queryDigit != null && queryDigit.trim().isNotEmpty) {
      final q = '%${queryDigit.trim()}%';
      whereParts.add(
        '(CAST(t.nominal_qris_unik AS TEXT) LIKE ? OR CAST(s.kode_unik_infaq AS TEXT) LIKE ? OR LOWER(s.nama) LIKE LOWER(?))',
      );
      args.addAll([q, q, q]);
    }
    final whereSql = whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    return db.rawQuery('''
      SELECT t.*, s.nama AS nama_santri, s.nama_wali, s.no_wa_wali, s.kode_unik_infaq, s.status_infaq
      FROM tagihan_infaq t
      JOIN santri s ON s.id = t.santri_id
      $whereSql
      ORDER BY t.periode_bulan DESC, t.status_pembayaran ASC, s.nama ASC
    ''', args);
  }

  Future<void> markTagihanTerkirim(int tagihanId) async {
    await db.update(
      'tagihan_infaq',
      {'status_pembayaran': 'TERKIRIM'},
      where: "id = ? AND status_pembayaran = 'BELUM_DIKIRIM'",
      whereArgs: [tagihanId],
    );
  }

  /// Marks bill `LUNAS` and atomically creates a matching `kas_tpq` income row (FR-06b).
  Future<void> markTagihanLunas(
    int tagihanId, {
    String metodeBayar = 'QRIS_UNIK',
    String? catatan,

    /// What really came in for this bill, when it differs from its own total
    /// (siblings paid together share one unique code).
    int? nominalDiterima,
  }) async {
    await db.transaction((txn) async {
      final rows = await txn.rawQuery('''
        SELECT t.*, s.nama AS nama_santri
        FROM tagihan_infaq t
        JOIN santri s ON s.id = t.santri_id
        WHERE t.id = ?
      ''', [tagihanId]);
      if (rows.isEmpty) return;
      final t = rows.first;
      if (t['status_pembayaran'] == 'LUNAS') return;

      final now = DateTime.now();
      await txn.update(
        'tagihan_infaq',
        {
          'status_pembayaran': 'LUNAS',
          'metode_bayar': metodeBayar,
          'tanggal_lunas': now.toIso8601String(),
          'catatan_pembayaran': catatan,
        },
        where: 'id = ?',
        whereArgs: [tagihanId],
      );

      await txn.insert('kas_tpq', {
        'tanggal': todayYmd(now),
        'jenis': 'MASUK',
        'kategori': 'Infaq Bulanan',
        'nominal': nominalDiterima ?? t['nominal_qris_unik'] as int,
        'keterangan': 'Infaq ${t['periode_bulan']} - ${t['nama_santri']} ($metodeBayar)',
        'tagihan_infaq_id': tagihanId,
        'created_at': now.toIso8601String(),
      });
    });
    _notifyCloudSync();
  }

  /// Reverts `LUNAS` back to `TERKIRIM` and atomically removes its linked `kas_tpq` row (FR-06b).
  Future<void> cancelTagihanLunas(int tagihanId) async {
    await db.transaction((txn) async {
      await txn.update(
        'tagihan_infaq',
        {
          'status_pembayaran': 'TERKIRIM',
          'metode_bayar': null,
          'tanggal_lunas': null,
          'catatan_pembayaran': 'Pembayaran dibatalkan',
        },
        where: 'id = ?',
        whereArgs: [tagihanId],
      );
      await txn.delete(
        'kas_tpq',
        where: 'tagihan_infaq_id = ?',
        whereArgs: [tagihanId],
      );
    });
  }

  /// Links infaq income rows that came from the cloud to their local bills.
  ///
  /// The cloud keeps only the text written by [markTagihanLunas], and without
  /// the link a cancelled payment would stay in the cash book. With [hapusSisa],
  /// for a phone that was just filled, rows of cancelled payments are dropped:
  /// the cloud never forgets them.
  Future<void> sambungkanKasInfaq({bool hapusSisa = false}) async {
    await db.transaction((txn) async {
      final kas = await txn.query(
        'kas_tpq',
        columns: ['id', 'keterangan'],
        where: "tagihan_infaq_id IS NULL AND jenis = 'MASUK' AND kategori = 'Infaq Bulanan'",
        orderBy: 'tanggal DESC, id DESC',
      );
      if (kas.isEmpty) return;
      final tagihan = await txn.rawQuery('''
        SELECT t.id, t.periode_bulan, t.status_pembayaran, s.nama,
               EXISTS (SELECT 1 FROM kas_tpq k WHERE k.tagihan_infaq_id = t.id) AS tersambung
        FROM tagihan_infaq t
        JOIN santri s ON s.id = t.santri_id
        ORDER BY t.id
      ''');
      final terpakai = {for (final t in tagihan) if (t['tersambung'] == 1) t['id']};
      for (final k in kas) {
        final ket = k['keterangan'] as String? ?? '';
        final cocok = tagihan.where((t) => ket.startsWith('Infaq ${t['periode_bulan']} - ${t['nama']} ('));
        final t = cocok.where((t) => t['status_pembayaran'] == 'LUNAS' && !terpakai.contains(t['id'])).firstOrNull;
        if (t != null) {
          terpakai.add(t['id']);
          await txn.update('kas_tpq', {'tagihan_infaq_id': t['id']}, where: 'id = ?', whereArgs: [k['id']]);
        } else if (hapusSisa && cocok.isNotEmpty) {
          await txn.delete('kas_tpq', where: 'id = ?', whereArgs: [k['id']]);
        }
      }
    });
  }

  Future<List<TagihanMatchCandidate>> listOpenTagihanCandidates() async {
    final openRows = await listTagihan(onlyUnpaid: true);
    // Compute combined group totals per (periode_bulan, grup_bayar_kode)
    final groupSums = <String, int>{};
    for (final r in openRows) {
      final gCode = r['grup_bayar_kode'] as int?;
      if (gCode != null) {
        final key = '${r['periode_bulan']}|$gCode';
        groupSums[key] = (groupSums[key] ?? 0) + (r['nominal_pokok'] as int);
      }
    }

    return openRows.map((r) {
      final gCode = r['grup_bayar_kode'] as int?;
      int? combinedTotal;
      if (gCode != null) {
        final key = '${r['periode_bulan']}|$gCode';
        combinedTotal = (groupSums[key] ?? 0) + gCode;
      }
      return TagihanMatchCandidate(
        tagihanId: r['id'] as int,
        santriId: r['santri_id'] as int,
        namaSantri: r['nama_santri'] as String,
        periodeBulan: r['periode_bulan'] as String,
        nominalQrisUnik: r['nominal_qris_unik'] as int,
        grupBayarKode: gCode,
        combinedGroupTotal: combinedTotal,
      );
    }).toList();
  }

  Future<List<Map<String, Object?>>> listKas({int limit = 100}) {
    return db.query(
      'kas_tpq',
      orderBy: 'tanggal DESC, id DESC',
      limit: limit,
    );
  }

  Future<({int totalMasuk, int totalKeluar, int saldo})> getKasSummary() async {
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN jenis = 'MASUK' THEN nominal ELSE 0 END), 0) AS masuk,
        COALESCE(SUM(CASE WHEN jenis = 'KELUAR' THEN nominal ELSE 0 END), 0) AS keluar
      FROM kas_tpq
    ''');
    final r = rows.first;
    final masuk = (r['masuk'] as int?) ?? 0;
    final keluar = (r['keluar'] as int?) ?? 0;
    return (totalMasuk: masuk, totalKeluar: keluar, saldo: masuk - keluar);
  }

  Future<int> addKasManual({
    required String jenis,
    required String kategori,
    required int nominal,
    String? keterangan,
    String? tanggalYmd,
  }) async {
    final now = DateTime.now();
    final id = await db.insert('kas_tpq', {
      'tanggal': tanggalYmd ?? todayYmd(now),
      'jenis': jenis,
      'kategori': kategori.trim(),
      'nominal': nominal,
      'keterangan': keterangan?.trim(),
      'tagihan_infaq_id': null,
      'created_at': now.toIso8601String(),
    });
    _notifyCloudSync();
    return id;
  }

  // ==================== JADWAL, LIBUR GLOBAL & PENGGANTI ====================

  Future<List<Map<String, Object?>>> listJadwal() {
    return db.rawQuery('''
      SELECT j.*, u.nama AS nama_ustadz, u.no_wa AS wa_ustadz
      FROM jadwal_kelas j
      JOIN ustadz u ON u.id = j.ustadz_utama_id
      WHERE j.is_active = 1
      ORDER BY j.hari_ke ASC, j.jam_mulai ASC
    ''');
  }

  Future<int> saveJadwal({
    int? id,
    required int hariKe,
    required String jamMulai,
    required String jamSelesai,
    required String namaKelas,
    required String ruangan,
    required int ustadzUtamaId,
  }) async {
    if (id == null) {
      return db.insert('jadwal_kelas', {
        'hari_ke': hariKe,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'nama_kelas': namaKelas.trim(),
        'ruangan': ruangan.trim(),
        'ustadz_utama_id': ustadzUtamaId,
        'is_active': 1,
      });
    }
    await db.update(
      'jadwal_kelas',
      {
        'hari_ke': hariKe,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'nama_kelas': namaKelas.trim(),
        'ruangan': ruangan.trim(),
        'ustadz_utama_id': ustadzUtamaId,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    _notifyCloudSync();
    return id;
  }

  Future<List<Map<String, Object?>>> listSesiByTanggal(String tanggalYmd) {
    final date = DateTime.parse(tanggalYmd);
    return db.rawQuery('''
      SELECT j.*, u.nama AS nama_ustadz_utama,
             s.id AS sesi_id,
             COALESCE(s.status_kehadiran_ustadz, 'HADIR') AS status_sesi,
             s.ustadz_pengganti_id,
             up.nama AS nama_ustadz_pengganti,
             up.no_wa AS wa_ustadz_pengganti,
             s.catatan AS catatan_sesi
      FROM jadwal_kelas j
      JOIN ustadz u ON u.id = j.ustadz_utama_id
      LEFT JOIN sesi_kelas s ON s.jadwal_id = j.id AND s.tanggal = ?
      LEFT JOIN ustadz up ON up.id = s.ustadz_pengganti_id
      WHERE j.hari_ke = ? AND j.is_active = 1
      ORDER BY j.jam_mulai ASC
    ''', [tanggalYmd, date.weekday]);
  }

  Future<void> markHariLiburGlobal(String tanggalYmd, {String? catatan}) async {
    final date = DateTime.parse(tanggalYmd);
    final jadwalRows = await db.query(
      'jadwal_kelas',
      where: 'hari_ke = ? AND is_active = 1',
      whereArgs: [date.weekday],
    );
    await db.transaction((txn) async {
      for (final j in jadwalRows) {
        await txn.insert(
          'sesi_kelas',
          {
            'jadwal_id': j['id'] as int,
            'tanggal': tanggalYmd,
            'status_kehadiran_ustadz': 'LIBUR',
            'ustadz_pengganti_id': null,
            'catatan': catatan ?? 'Hari Libur TPQ',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> setSesiStatus({
    required int jadwalId,
    required String tanggalYmd,
    required String status,
    int? ustadzPenggantiId,
    String? catatan,
  }) async {
    await db.insert(
      'sesi_kelas',
      {
        'jadwal_id': jadwalId,
        'tanggal': tanggalYmd,
        'status_kehadiran_ustadz': status,
        'ustadz_pengganti_id': ustadzPenggantiId,
        'catatan': catatan,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ==================== AUDIO RETENTION CLEANUP (FR-03) ====================

  Future<int> cleanupExpiredAudioFiles({DateTime? now}) async {
    final profile = await getProfile();
    final retentionDays = (profile?['audio_retention_days'] as int?) ?? 30;
    final cutoff = (now ?? DateTime.now()).subtract(Duration(days: retentionDays));
    final cutoffIso = cutoff.toIso8601String();

    final candidates = await db.query(
      'setoran_hafalan',
      where: 'wa_terkirim = 1 AND audio_path IS NOT NULL AND tanggal_waktu < ?',
      whereArgs: [cutoffIso],
    );
    var cleaned = 0;
    for (final row in candidates) {
      final path = row['audio_path'] as String?;
      if (path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
      await db.update(
        'setoran_hafalan',
        {'audio_path': null},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
      cleaned++;
    }
    return cleaned;
  }

  // ==================== OFFLINE DRAFT RELAY IMPORT (FR-01b) ====================

  Future<({int imported, int skipped, List<Map<String, dynamic>> unresolvedNewSantri})>
      importTpqDrafts(
    List<Map<String, dynamic>> drafts, {
    Map<String, int> newSantriResolution = const {},
  }) async {
    var imported = 0;
    var skipped = 0;
    final unresolved = <Map<String, dynamic>>[];

    for (final d in drafts) {
      final syncUuid = d['sync_uuid'] as String?;
      if (syncUuid == null) continue;

      final existingSetoran = await db.query(
        'setoran_hafalan',
        columns: ['id'],
        where: 'sync_uuid = ?',
        whereArgs: [syncUuid],
      );
      if (existingSetoran.isNotEmpty) {
        skipped++;
        continue;
      }

      final santriUuid = d['santri_uuid'] as String?;
      int? targetSantriId;
      if (santriUuid != null) {
        final sRows = await db.query(
          'santri',
          columns: ['id'],
          where: 'uuid = ?',
          whereArgs: [santriUuid],
        );
        if (sRows.isNotEmpty) {
          targetSantriId = sRows.first['id'] as int;
        }
      }

      if (targetSantriId == null) {
        final resolvedId = newSantriResolution[santriUuid ?? ''];
        if (resolvedId != null && resolvedId > 0) {
          targetSantriId = resolvedId;
        } else if (resolvedId == -1) {
          // -1 signals creating a new santri from the temporary draft payload
          targetSantriId = await saveSantri(
            nama: d['temp_nama_santri'] as String? ?? 'Santri Baru',
            namaWali: d['temp_nama_wali'] as String? ?? 'Wali Santri',
            noWaWali: d['temp_no_wa_wali'] as String?,
            levelBacaan: d['temp_level_bacaan'] as String? ?? 'Iqro Jilid 1',
          );
        } else {
          unresolved.add(d);
          continue;
        }
      }

      int? ustadzId;
      final ustadzUuid = d['ustadz_uuid'] as String?;
      if (ustadzUuid != null) {
        final uRows = await db.query(
          'ustadz',
          columns: ['id'],
          where: 'uuid = ?',
          whereArgs: [ustadzUuid],
        );
        if (uRows.isNotEmpty) {
          ustadzId = uRows.first['id'] as int;
        }
      }

      await db.insert('setoran_hafalan', {
        'sync_uuid': syncUuid,
        'santri_id': targetSantriId,
        'ustadz_id': ustadzId,
        'tanggal_waktu': d['tanggal_waktu'] as String? ?? DateTime.now().toIso8601String(),
        'metode_bacaan': d['metode_bacaan'] as String? ?? 'IQRO',
        'nomor_surat': d['nomor_surat'] as int?,
        'surat_atau_jilid': d['surat_atau_jilid'] as String? ?? '-',
        'ayat_mulai': d['ayat_mulai'] as int?,
        'ayat_selesai': d['ayat_selesai'] as int?,
        'ayat_atau_halaman': d['ayat_atau_halaman'] as String? ?? '-',
        'is_lulus_tasmi': (d['is_lulus_tasmi'] as int?) ?? 0,
        'nilai_kelancaran': d['nilai_kelancaran'] as String? ?? 'LANCAR',
        'nilai_tajwid': d['nilai_tajwid'] as String? ?? 'B+',
        'catatan_ustadz': d['catatan_ustadz'] as String?,
        'audio_path': null,
        'status_verifikasi': 'DRAFT',
        'pencatat_nama': d['pencatat_nama'] as String? ?? 'Mentor Sebaya',
        'wa_terkirim': 0,
      });
      imported++;
    }
    return (imported: imported, skipped: skipped, unresolvedNewSantri: unresolved);
  }

  // ==================== SAMPLE DATA LOADER (FR-15) ====================

  Future<void> loadSampleDemoData() async {
    await upsertProfile(
      namaTpq: 'TPQ Al-Ikhlas',
      namaKepalaTpq: 'Ust. Ahmad Fauzan',
      alamat: 'Jl. Masjid No. 12, Sukamaju',
      metodeBacaanDefault: 'IQRO',
      nominalInfaqDefault: 100000,
    );

    final u1 = await saveUstadz(
      nama: 'Ust. Ahmad Fauzan',
      noWa: '081234567890',
      spesialisasi: 'Tahfidz & Tilawati',
    );
    final u2 = await saveUstadz(
      nama: 'Ustadzah Siti Aminah',
      noWa: '081345678901',
      spesialisasi: 'Iqro & Doa Harian',
    );

    final s1 = await saveSantri(
      nama: 'Ahmad Zaki',
      namaWali: 'Bpk. Hendra',
      noWaWali: '081298765432',
      levelBacaan: 'Al-Qur\'an Juz 30',
      statusInfaq: 'REGULER',
    );
    final s2 = await saveSantri(
      nama: 'Aisyah Putri',
      namaWali: 'Bpk. Hendra',
      noWaWali: '081298765432',
      levelBacaan: 'Iqro Jilid 4',
      statusInfaq: 'REGULER',
    );
    await saveSantri(
      nama: 'Muhammad Rayyan',
      namaWali: 'Ibu Fatimah',
      noWaWali: '085611223344',
      levelBacaan: 'Iqro Jilid 2',
      statusInfaq: 'BEBAS_INFAQ',
    );

    await recordSetoran(
      santriId: s1,
      ustadzId: u1,
      metodeBacaan: 'TAHFIDZ_BARU',
      nomorSurat: 78,
      suratAtauJilid: 'An-Naba',
      ayatMulai: 1,
      ayatSelesai: 40,
      ayatAtauHalaman: 'ayat 1-40 (Khatam)',
      isLulusTasmi: true,
      nilaiKelancaran: 'LANCAR',
      nilaiTajwid: 'A',
      catatanUstadz: 'Makhraj baik, lanjut An-Nazi\'at.',
      pencatatNama: 'Ust. Ahmad Fauzan',
    );

    await recordSetoran(
      santriId: s2,
      ustadzId: u2,
      metodeBacaan: 'IQRO',
      suratAtauJilid: 'Iqro Jilid 4',
      ayatMulai: 1,
      ayatSelesai: 14,
      ayatAtauHalaman: 'hal. 14',
      nilaiKelancaran: 'LANCAR',
      nilaiTajwid: 'B+',
      catatanUstadz: 'Mad thabi\'i sudah rapi.',
      pencatatNama: 'Ustadzah Siti Aminah',
    );

    await saveJadwal(
      hariKe: DateTime.now().weekday,
      jamMulai: '16:00',
      jamSelesai: '17:15',
      namaKelas: 'Iqro & Tahfidz Sore',
      ruangan: 'Teras Masjid',
      ustadzUtamaId: u1,
    );

    await generateTagihanBulanan(currentMonthYm());
  }
}

class _SurahProgressAcc {
  final SurahMeta meta;
  String statusHafalan = 'BELUM';
  final Set<int> coveredAyat = {};
  int maxAyatSelesai = 0;
  String? tanggalLulus;
  String? terakhirDisetor;
  int intervalHari = 3;
  int jumlahLulusMurajaah = 0;
  String? jadwalMurajaahBerikutnya;

  _SurahProgressAcc(this.meta);
}
