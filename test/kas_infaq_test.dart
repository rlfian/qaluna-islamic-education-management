import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Cash book rows as a second phone receives them: text only, no bill link.
void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late TpqRepository repo;
  late Map<String, int> tagihan;

  Future<void> kasDariCloud(String tanggal, String keterangan, {String kategori = 'Infaq Bulanan'}) => db.insert('kas_tpq', {
        'tanggal': tanggal,
        'jenis': 'MASUK',
        'kategori': kategori,
        'nominal': 50001,
        'keterangan': keterangan,
        'created_at': '${tanggal}T10:00:00',
      });

  setUp(() async {
    db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
    repo = TpqRepository(db);
    await repo.upsertProfile(namaTpq: 'TPQ Al-Ikhlas', nominalInfaqDefault: 50000);
    for (final n in ['Nabila Zahra', 'Umar', 'Umar Abdullah']) {
      await repo.saveSantri(nama: n, namaWali: 'Wali $n', levelBacaan: 'Iqro Jilid 1');
    }
    await repo.generateTagihanBulanan('2026-12');
    tagihan = {for (final t in await repo.listTagihan()) t['nama_santri'] as String: t['id'] as int};
    await db.update('tagihan_infaq', {'status_pembayaran': 'LUNAS'},
        where: 'id IN (?, ?)', whereArgs: [tagihan['Nabila Zahra'], tagihan['Umar Abdullah']]);
  });
  tearDown(() => db.close());

  test('rows find their own bill, and cancelling a payment empties the cash book', () async {
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Nabila Zahra (TUNAI)');
    await kasDariCloud('2026-12-21', 'Infaq 2026-12 - Umar Abdullah (QRIS_UNIK)');
    await repo.sambungkanKasInfaq(hapusSisa: true);
    expect([for (final k in await repo.listKas()) k['tagihan_infaq_id']], [tagihan['Umar Abdullah'], tagihan['Nabila Zahra']]);

    await repo.cancelTagihanLunas(tagihan['Umar Abdullah']!);
    expect((await repo.getKasSummary()).saldo, 50001);
  });

  test('a fresh phone drops cancelled payments but keeps everything else', () async {
    await kasDariCloud('2026-12-01', 'Infaq 2026-12 - Nabila Zahra (TUNAI)');
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Nabila Zahra (TUNAI)');
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Umar (TUNAI)');
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Santri lama (TUNAI)');
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Umar (TUNAI)', kategori: 'Donasi');
    await repo.sambungkanKasInfaq(hapusSisa: true);
    final kas = await repo.listKas();
    expect(
      {for (final k in kas) (k['tanggal'], k['keterangan'], k['kategori'], k['tagihan_infaq_id'])},
      {
        ('2026-12-20', 'Infaq 2026-12 - Nabila Zahra (TUNAI)', 'Infaq Bulanan', tagihan['Nabila Zahra']),
        ('2026-12-20', 'Infaq 2026-12 - Santri lama (TUNAI)', 'Infaq Bulanan', null),
        ('2026-12-20', 'Infaq 2026-12 - Umar (TUNAI)', 'Donasi', null),
      },
    );
    expect(kas.length, 3);
  });

  test('a phone in use is only linked, nothing is deleted', () async {
    await repo.markTagihanLunas(tagihan['Umar']!, metodeBayar: 'TUNAI');
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Umar (TUNAI)');
    await kasDariCloud('2026-12-20', 'Infaq 2026-12 - Nabila Zahra (TUNAI)');
    await repo.sambungkanKasInfaq();
    final kas = await repo.listKas();
    expect(kas.length, 3);
    expect(kas.where((k) => k['tagihan_infaq_id'] == tagihan['Umar']).length, 1);
    expect(kas.where((k) => k['tagihan_infaq_id'] == tagihan['Nabila Zahra']).length, 1);
  });
}
