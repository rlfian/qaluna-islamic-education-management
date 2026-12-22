import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/main.dart';
import 'package:qaluna_tpq/services/auth_service.dart';
import 'package:qaluna_tpq/services/report_pdf_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/ui/screens/login_screen.dart';
import 'package:qaluna_tpq/ui/screens/setup_wizard_screen.dart';
import 'package:qaluna_tpq/ui/widgets/qaluna_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pumps until [finder] matches. Real I/O has no fixed duration, so a fixed
/// delay fails at random on a busy machine.
Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  final clock = Stopwatch()..start();
  while (finder.evaluate().isEmpty && clock.elapsed < const Duration(seconds: 10)) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  sqfliteFfiInit();

  group('TpqRepository SQLite Integration', () {
    test('handles setoran auto-prefill, tadarus separation, and deterministic recompute on delete', () async {
      final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
      final repo = TpqRepository(db);
      await repo.upsertProfile(namaTpq: 'TPQ Test', nominalInfaqDefault: 100000);
      final uId = await repo.saveUstadz(nama: 'Ustadz Ali');
      final sId = await repo.saveSantri(
        nama: 'Zaid',
        namaWali: 'Bpk. Umar',
        noWaWali: '081234567890',
        levelBacaan: 'Juz 30',
      );

      // 1. Record TADARUS_ALQURAN -> must NOT pollute progres_surat
      await repo.recordSetoran(
        santriId: sId,
        ustadzId: uId,
        metodeBacaan: 'TADARUS_ALQURAN',
        nomorSurat: 2,
        suratAtauJilid: 'Al-Baqarah',
        ayatMulai: 1,
        ayatSelesai: 10,
        ayatAtauHalaman: 'ayat 1-10',
        nilaiKelancaran: 'LANCAR',
        nilaiTajwid: 'B+',
        pencatatNama: 'Ustadz Ali',
      );
      expect((await repo.listProgresSurat(sId)).length, 0);

      // 2. Record TAHFIDZ_BARU partial 5 ayat (1-5) on An-Naba' -> PROSES 5/40 (NOT full!)
      await repo.recordSetoran(
        santriId: sId,
        ustadzId: uId,
        metodeBacaan: 'TAHFIDZ_BARU',
        nomorSurat: 78,
        suratAtauJilid: 'An-Naba',
        ayatMulai: 1,
        ayatSelesai: 5,
        ayatAtauHalaman: 'ayat 1-5',
        isLulusTasmi: false,
        nilaiKelancaran: 'LANCAR',
        nilaiTajwid: 'A',
        pencatatNama: 'Ustadz Ali',
      );
      final prog5 = await repo.listProgresSurat(sId);
      expect(prog5.length, 1);
      expect(prog5.first['status_hafalan'], 'PROSES');
      expect(prog5.first['ayat_tercapai'], 5);
      expect(prog5.first['jumlah_ayat'], 40);

      // 2b. Record next 5 ayat (6-10) -> PROSES 10/40
      await repo.recordSetoran(
        santriId: sId,
        ustadzId: uId,
        metodeBacaan: 'TAHFIDZ_BARU',
        nomorSurat: 78,
        suratAtauJilid: 'An-Naba',
        ayatMulai: 6,
        ayatSelesai: 10,
        ayatAtauHalaman: 'ayat 6-10',
        isLulusTasmi: false,
        nilaiKelancaran: 'LANCAR',
        nilaiTajwid: 'A',
        pencatatNama: 'Ustadz Ali',
      );
      final prog10 = await repo.listProgresSurat(sId);
      expect(prog10.first['ayat_tercapai'], 10);

      // 3. Record TAHFIDZ_BARU with isLulusTasmi=true on Al-Ikhlas -> LULUS_TASMI 4/4
      final tahfidzId = await repo.recordSetoran(
        santriId: sId,
        ustadzId: uId,
        metodeBacaan: 'TAHFIDZ_BARU',
        nomorSurat: 112,
        suratAtauJilid: 'Al-Ikhlas',
        ayatMulai: 1,
        ayatSelesai: 4,
        ayatAtauHalaman: 'ayat 1-4',
        isLulusTasmi: true,
        nilaiKelancaran: 'LANCAR',
        nilaiTajwid: 'A',
        pencatatNama: 'Ustadz Ali',
      );
      final progAfter = await repo.listProgresSurat(sId);
      expect(progAfter.length, 2);
      expect(progAfter.last['status_hafalan'], 'LULUS_TASMI');
      expect(progAfter.last['ayat_tercapai'], 4);

      // Auto-prefill check
      final pre = await repo.getAutoPrefillForSantri(sId);
      expect(pre?['ayat_mulai'], 5);

      // 4. Delete Al-Ikhlas setoran -> deterministic recomputation reverts Al-Ikhlas while keeping An-Naba' 10/40
      await repo.deleteSetoran(tahfidzId);
      final afterDel = await repo.listProgresSurat(sId);
      expect(afterDel.length, 1);
      expect(afterDel.first['nomor_surat'], 78);
      expect(afterDel.first['ayat_tercapai'], 10);

      await db.close();
    });

    test('infaq billing, sibling grouping, kas_tpq sync & cancel LUNAS, and global holiday', () async {
      final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
      final repo = TpqRepository(db);
      await repo.upsertProfile(namaTpq: 'TPQ Test', nominalInfaqDefault: 100000);
      final uId = await repo.saveUstadz(nama: 'Ustadz Ali');
      final s1 = await repo.saveSantri(
        nama: 'Anak 1',
        namaWali: 'Ibu Siti',
        noWaWali: '081111111111',
        levelBacaan: 'Iqro 1',
      );
      await repo.saveSantri(
        nama: 'Anak 2',
        namaWali: 'Ibu Siti',
        noWaWali: '+62 811 1111 1111',
        levelBacaan: 'Iqro 2',
      );
      final sFree = await repo.saveSantri(
        nama: 'Anak Yatim',
        namaWali: 'Ibu Aminah',
        levelBacaan: 'Iqro 1',
        statusInfaq: 'BEBAS_INFAQ',
      );

      final allSantri = await repo.listSantri();
      expect(
        allSantri.firstWhere((e) => e['id'] == sFree)['kode_unik_infaq'],
        isNull,
      );

      final created = await repo.generateTagihanBulanan('2026-12');
      expect(created, 2); // BEBAS_INFAQ skipped

      final bills = await repo.listTagihan(periodeBulan: '2026-12');
      expect(bills.first['grup_bayar_kode'], isNotNull);

      final billId = bills.firstWhere((b) => b['santri_id'] == s1)['id'] as int;
      await repo.markTagihanLunas(billId);
      expect((await repo.getKasSummary()).saldo, greaterThan(100000));

      // Cancel LUNAS must remove linked kas_tpq atomically
      await repo.cancelTagihanLunas(billId);
      expect((await repo.getKasSummary()).saldo, 0);

      // Global Holiday test
      await repo.saveJadwal(
        hariKe: DateTime.now().weekday,
        jamMulai: '16:00',
        jamSelesai: '17:00',
        namaKelas: 'Iqro Sore',
        ruangan: 'Teras',
        ustadzUtamaId: uId,
      );
      await repo.markHariLiburGlobal(TpqRepository.todayYmd());
      final kpi = await repo.getDashboardKpi();
      expect(kpi.isHariLiburTpq, isTrue);
      expect(kpi.kelasKosong, 0);

      // PDF generation smoke test
      final pdfBytes = await ReportPdfService.buildRaporSantriPdf(
        namaTpq: 'TPQ Test',
        namaKepalaTpq: 'Ust. Ali',
        ttdImagePath: null,
        namaSantri: 'Anak 1',
        namaWali: 'Ibu Siti',
        levelBacaan: 'Iqro 1',
        nilaiTajwid: 'A',
        catatanRapor: 'Bagus',
        recentSetoran: const [],
        totalLulusTasmi: 0,
      );
      expect(pdfBytes.length, greaterThan(500));

      await db.close();
    });
  });

  group('QALUNA Production Auth & Widget Tests', () {
    testWidgets('SetupWizardScreen has no demo button, creates real TPQ + PIN, and supports LoginScreen', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);

        await tester.pumpWidget(QalunaApp(repo: repo));
        await pumpUntilFound(tester, find.text('Daftarkan TPQ baru'));

        // A build without cloud settings has no sign-in page.
        expect(find.textContaining('Selamat datang'), findsNothing);
        expect(find.text('Daftarkan TPQ baru'), findsOneWidget);
        expect(find.textContaining('Data Contoh'), findsNothing);

        await tester.tap(find.text('Daftarkan TPQ baru'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await tester.pump();

        Future<void> tap(String label) async {
          await tester.tap(find.text(label).last);
          await tester.pump(const Duration(milliseconds: 500));
        }

        await tester.enterText(find.byType(TextField).at(0), 'TPQ Nurul Huda');
        await tester.enterText(find.byType(TextField).at(1), 'Ust. Mansur');
        await tap('Lanjut');
        await pumpUntilFound(tester, find.text('Santri pertama'));
        await tap('Nanti saja');
        await pumpUntilFound(tester, find.text('PIN keuangan'));
        // No way past the PIN: it protects this phone from now on.
        expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
        await tester.enterText(find.byType(TextField).at(1), '1234');
        await tester.pump();
        await tap('Selesai');
        await pumpUntilFound(tester, find.text('Raknya masih kosong'));
        expect(find.text('TPQ Nurul Huda'), findsOneWidget);
        expect(await AuthService.loadSavedSessionJson(), isNotNull);

        // The same PIN guards the money pages.
        await tester.pump(const Duration(seconds: 1));
        await tap('Kas');
        await pumpUntilFound(tester, find.text('Masukkan PIN keuangan'));
        expect(find.text('Buku kas'), findsNothing);
        for (final x in ['1', '2', '3', '4']) {
          await tap(x);
        }
        await pumpUntilFound(tester, find.text('Buku kas'));
        await tap('Beranda');

        await tester.tap(find.byTooltip('Akun'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Keluar'));
        await pumpUntilFound(tester, find.text('Masuk sebagai siapa?'));
        expect(await AuthService.loadSavedSessionJson(), isNull);

        await tap('Kepala TPQ');
        await tester.enterText(find.byType(TextField).first, '9999');
        await tap('Masuk');
        await pumpUntilFound(tester, find.text('PIN-nya belum cocok. Coba lagi.'));
        expect(find.text('PIN-nya belum cocok. Coba lagi.'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, '1234');
        await tap('Masuk');
        await pumpUntilFound(tester, find.text('Raknya masih kosong'));
        expect(await AuthService.loadSavedSessionJson(), isNotNull);

        await db.close();
      });
    });

    testWidgets('Setup wizard asks for the TPQ name first', (tester) async {
      tester.view.physicalSize = const Size(360, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late final TpqRepository repo;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        repo = TpqRepository(await DatabaseHelper.openTestDatabase(databaseFactoryFfi));
      });
      await tester.pumpWidget(MaterialApp(home: SetupWizardScreen(repo: repo, onCompleted: (_) {})));
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('Tulis nama TPQ dulu.').hitTestable(), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField).first).focusNode!.hasFocus, isTrue);
      await tester.runAsync(() => repo.db.close());
    });

    testWidgets('A grade saves the setoran at once and can be undone', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        await repo.upsertProfile(namaTpq: 'TPQ Al-Ikhlas');
        final u = await repo.saveUstadz(nama: 'Ust. Ahmad');
        final s = await repo.saveSantri(nama: 'Dimas Saputra', namaWali: 'Ibu Ratna', levelBacaan: 'Iqro Jilid 2');
        await repo.recordSetoran(
          santriId: s,
          metodeBacaan: 'IQRO',
          suratAtauJilid: 'Iqro Jilid 2',
          ayatMulai: 18,
          ayatSelesai: 18,
          ayatAtauHalaman: 'hal. 18',
          nilaiKelancaran: 'LANCAR',
          nilaiTajwid: 'A',
          pencatatNama: 'Ust. Ahmad',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
        );
        await tester.pumpWidget(QalunaApp(
          repo: repo,
          initialSession: LoginSession(role: QalunaRole.ustadz, ustadzId: u, ustadzNama: 'Ust. Ahmad'),
        ));
        await pumpUntilFound(tester, find.text('Mulai simak'));
        expect(find.text('Lanjut halaman 19'), findsOneWidget);
        await tester.tap(find.text('Mulai simak'));
        await pumpUntilFound(tester, find.text('Pilih tajwid dulu, lalu nilainya'));
        await tester.pump(const Duration(milliseconds: 500));

        // Nothing is saved before the tajwid is chosen.
        await tester.tap(find.text('Lancar'));
        await tester.pump(const Duration(milliseconds: 500));
        expect((await repo.listSetoran()).length, 1);

        await tester.ensureVisible(find.text('B+'));
        await tester.pump();
        await tester.tap(find.text('B+'));
        await tester.pump();
        await tester.tap(find.text('Lancar'));
        await pumpUntilFound(tester, find.text('Dimas lancar, tersimpan'));
        final baru = (await repo.listSetoran()).first;
        expect((baru['ayat_selesai'], baru['nilai_tajwid'], baru['nilai_kelancaran']), (19, 'B+', 'LANCAR'));

        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Urungkan'));
        await pumpUntilFound(tester, find.text('Mulai simak'));
        expect((await repo.listSetoran()).length, 1);
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
    });

    testWidgets('Rapor gate opens only the family whose number was typed', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        await repo.upsertProfile(namaTpq: 'TPQ Al-Ikhlas');
        for (final (nama, wa) in [
          ('Ahmad', '081200001111'),
          ('Budi', '081200002222'),
          ('Citra', '081200002222'),
          ('Dewi', '081200003333'),
          ('Eka', '085700003333'),
        ]) {
          await repo.saveSantri(nama: nama, namaWali: 'Wali $nama', noWaWali: wa, levelBacaan: 'Iqro Jilid 1');
        }
        await tester.pumpWidget(QalunaApp(repo: repo, initialSession: const LoginSession(role: QalunaRole.wali)));
        await pumpUntilFound(tester, find.text('Rapor anak'));
        await pumpUntilFound(tester, find.text('Buka rapor'));

        Future<void> coba(String kode) async {
          await tester.enterText(find.byType(EditableText), kode);
          await tester.pump();
          await tester.tap(find.text('Buka rapor'));
          await tester.pump();
        }

        // Wrong digits, and digits shared by two families, stay closed.
        for (final kode in ['9999', '3333']) {
          await coba(kode);
          expect(find.textContaining('belum cocok'), findsOneWidget, reason: kode);
          expect(find.byType(QalunaNavBar), findsNothing, reason: kode);
        }
        await coba('2222');
        await pumpUntilFound(tester, find.text('Budi'));
        expect(find.text('Citra'), findsOneWidget);
        for (final lain in ['Ahmad', 'Dewi', 'Eka']) {
          expect(find.text(lain), findsNothing, reason: lain);
        }
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
    });

    testWidgets('All 4 authenticated role sessions render cleanly', (tester) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await AuthService.setKepalaPin('123456');
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        await repo.upsertProfile(namaTpq: 'TPQ Al-Ikhlas', nominalInfaqDefault: 100000);
        final uId = await repo.saveUstadz(nama: 'Ust. Ahmad');
        final sId = await repo.saveSantri(
          nama: 'Zaki',
          namaWali: 'Bpk. Hendra',
          noWaWali: '081234567890',
          levelBacaan: 'Juz 30',
        );

        final sessions = [
          const LoginSession(role: QalunaRole.kepala),
          LoginSession(role: QalunaRole.ustadz, ustadzId: uId, ustadzNama: 'Ust. Ahmad'),
          LoginSession(role: QalunaRole.wali, waliSantriId: sId),
          const LoginSession(role: QalunaRole.mentor, mentorNama: 'Kakak Ali'),
        ];

        for (final session in sessions) {
          await tester.pumpWidget(QalunaApp(repo: repo, initialSession: session));
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          await pumpUntilFound(tester, find.byType(QalunaNavBar));
          expect(find.byType(QalunaNavBar), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        }

        await db.close();
      });
    });
  });
}
