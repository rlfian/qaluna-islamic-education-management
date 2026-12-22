import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/services/berkas_santri.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<(List<List<Object?>>, int)> impor(Uint8List bytes) async {
    final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
    final repo = TpqRepository(db);
    final out = await repo.importSantri(bacaBerkasSantri(bytes));
    final rows = [
      for (final s in await repo.listSantri())
        [s['nama'], s['nama_wali'], s['no_wa_wali'], s['level_bacaan'], s['status_infaq']],
    ];
    await db.close();
    return (rows, out.skippedDuplicates);
  }

  test('an Excel file with a title row and its own column order', () async {
    final (rows, ganda) = await impor(File('test/data/santri.xlsx').readAsBytesSync());
    expect(rows, unorderedEquals([
      ['Aisyah Putri', 'Bapak Hendra', '6281200001111', 'Iqro Jilid 4', 'REGULER'],
      ['Budi, S', 'Wali Budi, S', '6281200002222', 'Juz 30', 'BEBAS_INFAQ'],
      ['Citra', 'Ibu Citra', null, 'Iqro Jilid 1', 'SUBSIDI'],
    ]));
    expect(ganda, 1);
  });

  test('CSV with and without headings, commas or semicolons', () async {
    const want = [
      ['Ali', 'Bapak Ali', '6281200003333', 'Iqro Jilid 2', 'SUBSIDI'],
    ];
    for (final csv in [
      'nama,nama_wali,no_wa_wali,level_bacaan,status_infaq\r\nAli,Bapak Ali,081200003333,Iqro Jilid 2,SUBSIDI\r\n',
      'Ali,Bapak Ali,081200003333,Iqro Jilid 2,SUBSIDI',
      '\uFEFFNama;Wali;Nomor WA;Jilid;Infaq\n"Ali";"Bapak Ali";081200003333;2;Subsidi',
    ]) {
      expect((await impor(utf8.encode(csv))).$1, want, reason: csv);
    }
  });

  test('other files are refused', () {
    expect(() => bacaBerkasSantri(Uint8List.fromList([0xD0, 0xCF, 0x11, 0, 1])), throwsFormatException);
    expect(() => bacaBerkasSantri(Uint8List.fromList([0x50, 0x4B, 3, 4, 9, 9])), throwsFormatException);
  });
}
