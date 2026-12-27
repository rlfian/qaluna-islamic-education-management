import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/mushaf.dart';
import 'package:qaluna_tpq/data/surah_lookup.dart';
import 'package:qaluna_tpq/theme/qaluna_theme.dart';
import 'package:qaluna_tpq/ui/screens/simak/simak_page.dart';
import 'package:qaluna_tpq/ui/widgets/jilid_widgets.dart';
import 'package:qaluna_tpq/ui/widgets/qaluna_widgets.dart';

Map<String, Object?> _r(String metode, int? nomor, String materi, int a, int b, [String nilai = 'LANCAR']) => {
  'metode_bacaan': metode,
  'nomor_surat': nomor,
  'surat_atau_jilid': materi,
  'ayat_mulai': a,
  'ayat_selesai': b,
  'nilai_kelancaran': nilai,
};
Map<String, Object?> _hal(int a, [int? b, String nilai = 'LANCAR']) =>
    _r('TADARUS_ALQURAN', null, "Al-Qur'an", a, b ?? a, nilai);

void main() {
  test('604 pages cover all 6236 ayat without a gap', () {
    var ayat = 0;
    for (var h = 1; h <= Mushaf.jumlahHalaman; h++) {
      final a = Mushaf.awalHalaman(h), b = Mushaf.akhirHalaman(h);
      for (var s = a.surat.nomor; s <= b.surat.nomor; s++) {
        final dari = s == a.surat.nomor ? a.ayat : 1;
        final sampai = s == b.surat.nomor ? b.ayat : SurahLookup.byNomor(s)!.jumlahAyat;
        expect(sampai, greaterThanOrEqualTo(dari), reason: 'halaman $h');
        for (var y = dari; y <= sampai; y++) {
          expect(Mushaf.halamanAyat(s, y), h, reason: '$s:$y');
        }
        ayat += sampai - dari + 1;
      }
    }
    expect(ayat, 6236);
  });

  test('juz agree with the surah list and the printed mushaf', () {
    for (final s in SurahLookup.all) {
      expect(Mushaf.juzAyat(s.nomor, 1), s.juzAwal, reason: s.nama);
      expect(Mushaf.juzAyat(s.nomor, s.jumlahAyat), s.juzAkhir, reason: s.nama);
    }
    expect([for (final j in [1, 2, 7, 15, 29, 30]) Mushaf.halamanJuz(j)], [1, 22, 121, 282, 562, 582]);
    expect((Mushaf.juzHalaman(21), Mushaf.juzHalaman(22), Mushaf.juzHalaman(604)), (1, 2, 30));
    expect(Mushaf.halamanAyat(2, 255), 42);
    expect(Mushaf.halamanAyat(36, 1), 440);
  });

  test('the next lesson for santri who read the whole mushaf', () {
    (String, int?, int, int) next(List<Map<String, Object?>> riwayat, String level) {
      final b = Bacaan.berikutnya(riwayat, level);
      return (b.metode, b.nomorSurat, b.mulai, b.selesai);
    }

    expect(next(const [], "Al-Qur'an"), ('TADARUS_ALQURAN', null, 1, 1));
    expect(next(const [], 'Juz 5'), ('TADARUS_ALQURAN', null, 82, 82));
    expect(next(const [], 'Juz 30'), ('TAHFIDZ_BARU', 114, 1, 6));
    expect(next([_hal(44, 45)], "Al-Qur'an"), ('TADARUS_ALQURAN', null, 46, 46));
    expect(next([_hal(44, 45, 'ULANG')], "Al-Qur'an"), ('TADARUS_ALQURAN', null, 44, 45));
    expect(next([_hal(604)], "Al-Qur'an"), ('TADARUS_ALQURAN', null, 1, 1));
    // From one surah to the next while reading by ayat.
    expect(next([_r('TADARUS_ALQURAN', 2, 'Al-Baqarah', 280, 286)], "Al-Qur'an"), ('TADARUS_ALQURAN', 3, 1, 5));
    // Moved up from Iqro: the level decides, not the last page of Iqro.
    final iqro = [_r('IQRO', null, 'Iqro Jilid 6', 30, 30)];
    expect(next(iqro, "Al-Qur'an"), ('TADARUS_ALQURAN', null, 1, 1));
    expect(next(iqro, 'Iqro Jilid 6'), ('IQRO', null, 31, 31));
    expect(Bacaan.berikutnya([_r('IQRO', null, 'Iqro Jilid 4', 30, 30)], 'Iqro Jilid 5').materi, 'Iqro Jilid 5');
  });

  test('memorising goes backwards in Juz 30 and forwards from Al-Baqarah', () {
    int? next(List<(int, int)> s) => Bacaan.berikutnya([
      for (final (n, y) in s) _r('TAHFIDZ_BARU', n, SurahLookup.byNomor(n)!.nama, 1, y),
    ], '').nomorSurat;
    expect(next([(114, 6)]), 113);
    expect(next([(78, 40), (79, 46)]), 77);
    expect(next([(77, 50), (78, 40)]), 76);
    expect(next([(2, 286)]), 3);
    expect(next([(3, 200), (2, 286)]), 4);
    expect(next([(67, 30)]), 68);
  });

  test('what people read about a page of the mushaf', () {
    expect(isiSetoran(_hal(45)), "Al-Qur'an halaman 45");
    expect(isiSetoran(_hal(45, 47)), "Al-Qur'an halaman 45 sampai 47");
    expect(lanjutan(_hal(61)), 'Lanjut halaman 62, juz 4');
    expect(lanjutan(_hal(604)), 'Khatam 30 juz');
    expect(jilidDanLanjutan('Juz 30', _hal(44)), "Al-Qur'an, halaman 45, juz 3");
    expect(posisi(_hal(44)), 'halaman 44, juz 3');
    expect(const Bacaan.mushaf(45).capaian(), 'hal. 45, juz 3');
    expect(Jilid.dariSetoran(_hal(45)).mark, '3');
    expect(Jilid.dariSetoran(_r('TAHFIDZ_BARU', 2, 'Al-Baqarah', 1, 5)).mark, '1');
    expect(Jilid.dariSetoran(_r('TAHFIDZ_BARU', 114, 'An-Nas', 1, 6)).mark, '30');
    expect(Jilid.dariSetoran(_r('IQRO', null, 'Iqro Jilid 4', 1, 6)).key, 'j4');
  });

  Future<void> pasang(WidgetTester tester, Widget anak) async {
    tester.view
      ..physicalSize = const Size(360, 760)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildQalunaTheme(), home: anak));
    await tester.pumpAndSettle();
  }

  testWidgets('both Qur\'an books can be chosen', (tester) async {
    var level = 'Iqro Jilid 1';
    await pasang(
      tester,
      Scaffold(
        body: StatefulBuilder(builder: (_, set) => PilihJilid(value: level, onChanged: (v) => set(() => level = v))),
      ),
    );
    await tester.tap(find.text("Qur'an"));
    await tester.pumpAndSettle();
    expect(level, "Al-Qur'an");
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    expect(level, 'Juz 30');
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text on a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pasang(tester, const SimakPage(nama: 'Zaid', terakhir: 'Terakhir', bacaan: Bacaan.mushaf(603, 604)));
    expect(tester.takeException(), isNull, reason: 'simak');
    await tester.tap(find.text('Al-Kafirun'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'juz');
    await tester.tap(find.text('Per surat'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'surat');
  });

  testWidgets('listening by page: typed page, juz list, continue, by surah', (tester) async {
    await pasang(
      tester,
      SimakPage(
        nama: 'Zaid',
        terakhir: 'Terakhir halaman 44, lancar',
        bacaan: const Bacaan.mushaf(45),
        riwayat: [_hal(44), _r('TAHFIDZ_BARU', 78, 'An-Naba', 1, 5)],
      ),
    );
    expect(find.text('Dari halaman'), findsOneWidget);
    expect(find.text('Juz 3, Al-Baqarah 265 sampai 269'), findsOneWidget);

    Future<void> buka() async {
      await tester.tap(find.bySemanticsLabel(RegExp('Ganti jilid atau materi')).first);
      await tester.pumpAndSettle();
    }

    await buka();
    expect(find.text('Halaman 45, juz 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '604');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Halaman 604'));
    await tester.pumpAndSettle();
    expect(find.text('Juz 30, Al-Ikhlas 1 sampai An-Nas 6'), findsOneWidget);

    await buka();
    await tester.tap(find.text('Juz 2'));
    await tester.pumpAndSettle();
    expect(find.text('Juz 2, Al-Baqarah 142 sampai 145'), findsOneWidget);

    await buka();
    await tester.tap(find.text('Per surat'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'yasin');
    await tester.pumpAndSettle();
    if (find.byType(RuledRow).evaluate().isEmpty) {
      await tester.enterText(find.byType(TextField), '36');
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byType(RuledRow).first);
    await tester.pumpAndSettle();
    expect(find.text('Dari ayat'), findsOneWidget);
    expect(find.text('Juz 22, halaman 440'), findsOneWidget);

    // Memorising goes on where it stopped, also after reading.
    await buka();
    final hafalan = find.text('Hafalan baru');
    await tester.ensureVisible(hafalan);
    await tester.pumpAndSettle();
    await tester.tap(hafalan);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(find.text('Juz 30, halaman 582'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
