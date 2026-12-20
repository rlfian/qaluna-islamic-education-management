import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/main.dart';
import 'package:qaluna_tpq/services/auth_service.dart';
import 'package:qaluna_tpq/services/report_pdf_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/ui/screens/login_screen.dart';
import 'package:qaluna_tpq/ui/screens/setup_wizard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pumps until [finder] matches. Real I/O has no fixed duration, so a fixed
/// delay fails at random on a busy machine.
Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  final clock = Stopwatch()..start();
  while (finder.evaluate().isEmpty &&
      clock.elapsed < const Duration(seconds: 10)) {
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
      await repo.upsertProfile(
        namaTpq: 'TPQ Test',
        nominalInfaqDefault: 100000,
      );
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
      await repo.upsertProfile(
        namaTpq: 'TPQ Test',
        nominalInfaqDefault: 100000,
      );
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
    testWidgets(
      'SetupWizardScreen has no demo button, creates real TPQ + PIN, and supports LoginScreen',
      (tester) async {
        await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues({});
          final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
          final repo = TpqRepository(db);

          await tester.pumpWidget(QalunaApp(repo: repo));
          await pumpUntilFound(tester, find.text('Selamat Datang di QALUNA'));

          expect(find.text('Selamat Datang di QALUNA'), findsOneWidget);
          expect(find.text('Masuk dengan Akun Google'), findsOneWidget);
          expect(find.text('Daftarkan TPQ Baru'), findsOneWidget);
          expect(find.textContaining('Data Contoh'), findsNothing);

          await tester.tap(find.text('Daftarkan TPQ Baru'));
          await Future<void>.delayed(const Duration(milliseconds: 200));
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 200));
          await tester.pump();

          final fields = find.byType(TextField);
          await tester.enterText(fields.at(0), 'TPQ Nurul Huda');
          await tester.enterText(fields.at(1), 'Ust. Mansur');
          await tester.enterText(fields.at(3), 'Ust. Mansur');
          await tester.ensureVisible(fields.at(4));
          await tester.enterText(fields.at(4), '123456');
          await tester.ensureVisible(fields.at(5));
          await tester.enterText(fields.at(5), '123456');

          final nextBtn = find.text('Simpan & Lanjut Tambah Santri');
          await tester.ensureVisible(nextBtn);
          await tester.pump();
          await tester.tap(nextBtn);
          await pumpUntilFound(
            tester,
            find.textContaining('2. Tambah Data Santri'),
          );

          expect(find.textContaining('2. Tambah Data Santri'), findsOneWidget);

          final toStep3 = find.text('Lanjut Pengaturan Infaq');
          await tester.ensureVisible(toStep3);
          await tester.pump();
          await tester.tap(toStep3);

          final finishBtn = find.text('Selesai & Masuk QALUNA');
          await pumpUntilFound(tester, finishBtn);
          await tester.ensureVisible(finishBtn);
          await tester.pump();
          await tester.tap(finishBtn);
          await pumpUntilFound(tester, find.text('TPQ NURUL HUDA'));

          expect(find.text('TPQ NURUL HUDA'), findsOneWidget);
          expect(find.text('Santri Hadir Hari Ini'), findsOneWidget);
          expect(await AuthService.loadSavedSessionJson(), isNotNull);

          // Logout -> Role Gateway must appear, then tap Kepala portal & verify wrong PIN rejected
          await tester.tap(find.text('Keluar'));
          await pumpUntilFound(tester, find.text('Pilih Portal Akun Anda'));
          expect(find.text('Pilih Portal Akun Anda'), findsOneWidget);
          expect(await AuthService.loadSavedSessionJson(), isNull);

          await tester.tap(find.text('Kepala / Admin / Bendahara'));
          await tester.pump();

          await tester.enterText(find.byType(TextField).first, '999999');
          await tester.tap(find.text('Masuk sebagai Kepala TPQ'));
          await pumpUntilFound(
            tester,
            find.textContaining('PIN Kepala TPQ salah'),
          );
          expect(find.textContaining('PIN Kepala TPQ salah'), findsOneWidget);

          await tester.enterText(find.byType(TextField).first, '123456');
          await tester.tap(find.text('Masuk sebagai Kepala TPQ'));
          await pumpUntilFound(tester, find.text('Santri Hadir Hari Ini'));
          expect(find.text('Santri Hadir Hari Ini'), findsOneWidget);
          expect(await AuthService.loadSavedSessionJson(), isNotNull);

          await db.close();
        });
      },
    );

    testWidgets(
      'Setup wizard shows a visible error when the first PIN is empty',
      (tester) async {
        tester.view.physicalSize = const Size(360, 560);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        late final TpqRepository repo;
        await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues({});
          repo = TpqRepository(
            await DatabaseHelper.openTestDatabase(databaseFactoryFfi),
          );
        });
        await tester.pumpWidget(
          MaterialApp(
            home: SetupWizardScreen(
              repo: repo,
              onCompleted: (_) {},
              onRestoredNeedLogin: () {},
            ),
          ),
        );
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Ali');
        await tester.ensureVisible(fields.at(5));
        await tester.enterText(fields.at(5), '1234');
        final nextBtn = find.text('Simpan & Lanjut Tambah Santri');
        await tester.ensureVisible(nextBtn);
        await tester.pumpAndSettle();
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('PIN wajib diisi').hitTestable(),
          findsOneWidget,
        );
        expect(
          tester.widget<TextField>(fields.at(4)).focusNode!.hasFocus,
          isTrue,
        );
        await tester.runAsync(() => repo.db.close());
      },
    );

    testWidgets('All 4 authenticated role sessions render cleanly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await AuthService.setKepalaPin('123456');
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        await repo.upsertProfile(
          namaTpq: 'TPQ Al-Ikhlas',
          nominalInfaqDefault: 100000,
        );
        final uId = await repo.saveUstadz(nama: 'Ust. Ahmad');
        final sId = await repo.saveSantri(
          nama: 'Zaki',
          namaWali: 'Bpk. Hendra',
          noWaWali: '081234567890',
          levelBacaan: 'Juz 30',
        );

        final sessions = [
          const LoginSession(role: QalunaRole.kepala),
          LoginSession(
            role: QalunaRole.ustadz,
            ustadzId: uId,
            ustadzNama: 'Ust. Ahmad',
          ),
          LoginSession(role: QalunaRole.wali, waliSantriId: sId),
          const LoginSession(role: QalunaRole.mentor, mentorNama: 'Kakak Ali'),
        ];

        for (final session in sessions) {
          await tester.pumpWidget(
            QalunaApp(repo: repo, initialSession: session),
          );
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          expect(find.text('TPQ AL-IKHLAS'), findsOneWidget);
        }

        await db.close();
      });
    });
  });
}
