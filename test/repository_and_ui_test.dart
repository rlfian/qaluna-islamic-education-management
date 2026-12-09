import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/main.dart';
import 'package:qaluna_tpq/services/report_pdf_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/ui/screens/setup_wizard_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

      // 2. Record TAHFIDZ_BARU with isLulusTasmi=true -> LULUS_TASMI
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
      expect(progAfter.length, 1);
      expect(progAfter.first['status_hafalan'], 'LULUS_TASMI');

      // Auto-prefill check
      final pre = await repo.getAutoPrefillForSantri(sId);
      expect(pre?['ayat_mulai'], 5);

      // 3. Delete setoran -> deterministic recomputation reverts progres_surat & nilai_tajwid_terakhir
      await repo.deleteSetoran(tahfidzId);
      expect((await repo.listProgresSurat(sId)).length, 0);
      final santriRow = (await repo.listSantri()).first;
      expect(santriRow['nilai_tajwid_terakhir'], 'B+');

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

  group('QALUNA Widget Smoke Tests', () {
    testWidgets('SetupWizardScreen loads sample data and navigates to KepalaShell', (tester) async {
      await tester.runAsync(() async {
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);

        await tester.pumpWidget(QalunaApp(repo: repo));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();

        expect(find.text('QALUNA'), findsOneWidget);
        final demoBtn = find.text('Muat Data Contoh (Siap Coba)');
        expect(demoBtn, findsOneWidget);
        await tester.ensureVisible(demoBtn);
        await tester.pump();
        await tester.tap(demoBtn);
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await tester.pump();

        expect(find.text('TPQ Al-Ikhlas'), findsOneWidget);
        expect(find.text('Santri Hadir Hari Ini'), findsOneWidget);

        await db.close();
      });
    });

    testWidgets('All 4 roles render cleanly without errors', (tester) async {
      await tester.runAsync(() async {
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        await repo.loadSampleDemoData();

        for (final role in QalunaRole.values) {
          await tester.pumpWidget(QalunaApp(repo: repo, initialRole: role));
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          expect(find.text('TPQ Al-Ikhlas'), findsOneWidget);
        }

        await db.close();
      });
    });
  });
}
