import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/ui/widgets/jilid_widgets.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('Jilid.fromLevel reads the free-text level', () {
    const expected = {
      'Iqro Jilid 1': ('j1', '1'),
      'iqro 6': ('j6', '6'),
      'Ummi Jilid 3': ('j3', '3'),
      'Juz 30': ('quran', '30'),
      "Al-Qur'an Juz 1": ('quran', '1'),
      "Al-Qur'an": ('quran', "Qur'an"),
      'Iqro Jilid 9': ('lain', 'Lain'),
      '': ('lain', 'Lain'),
    };
    expected.forEach((level, want) {
      final j = Jilid.fromLevel(level);
      expect((j.key, j.mark), want, reason: level);
    });
    expect(Jilid.fromLevel(null).key, 'lain');
  });

  test('lanjutan never points past the end of a surah', () {
    Map<String, Object?> quran(int selesai) => {
          'metode_bacaan': 'TAHFIDZ_BARU',
          'nomor_surat': 78,
          'surat_atau_jilid': 'An-Naba',
          'ayat_selesai': selesai,
        };
    expect(lanjutan(null), 'Belum pernah setoran');
    expect(lanjutan({'metode_bacaan': 'IQRO', 'surat_atau_jilid': 'Iqro Jilid 4', 'ayat_selesai': 14}), 'Lanjut halaman 15');
    expect(lanjutan(quran(5)), 'Lanjut An-Naba ayat 6');
    expect(lanjutan(quran(40)), 'An-Naba sudah selesai');
  });

  test('latest setoran and weekly attendance per santri', () async {
    sqfliteFfiInit();
    final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
    final repo = TpqRepository(db);
    final a = await repo.saveSantri(nama: 'A', namaWali: 'W', noWaWali: '081234567890', levelBacaan: 'Iqro Jilid 1');
    final b = await repo.saveSantri(nama: 'B', namaWali: 'W', noWaWali: '081234567890', levelBacaan: 'Iqro Jilid 2');
    for (final (selesai, status) in [(3, 'VERIFIED'), (4, 'VERIFIED'), (9, 'DRAFT')]) {
      await repo.recordSetoran(
        santriId: a,
        metodeBacaan: 'IQRO',
        suratAtauJilid: 'Iqro Jilid 1',
        ayatMulai: 1,
        ayatSelesai: selesai,
        ayatAtauHalaman: 'hal. $selesai',
        nilaiKelancaran: 'LANCAR',
        nilaiTajwid: 'A',
        statusVerifikasi: status,
        pencatatNama: 'U',
      );
    }
    final latest = await repo.latestSetoranBySantri();
    expect(latest.keys, [a]);
    expect(latest[a]!['ayat_selesai'], 4);

    await repo.saveBatchPresensi('2026-12-21', {a: 'HADIR', b: 'IZIN'});
    await repo.saveBatchPresensi('2026-12-28', {b: 'HADIR'});
    expect(await repo.getPresensiSantri(b, '2026-12-21', '2026-12-27'), {'2026-12-21': 'IZIN'});
    await db.close();
  });
}
