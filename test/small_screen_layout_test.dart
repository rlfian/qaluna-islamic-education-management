import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/main.dart';
import 'package:qaluna_tpq/services/auth_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/ui/screens/login_screen.dart';
import 'package:qaluna_tpq/ui/widgets/qaluna_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens every portal, tab and main dialog on a small phone with long names
/// and enlarged text. Any overflow or exception fails the test.
void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    // The default test font is far wider than the real one.
    final dir =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final name in [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]) {
      loader.addFont(
        File('$dir/$name').readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    }
    await loader.load();
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('no overflow on 360x640 at text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final problems = <String>[];
      var where = '';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (_) async => null,
      );
      final oldOnError = FlutterError.onError;
      FlutterError.onError = (d) => problems.add(
        '$where: ${d.exceptionAsString().split('\n').first} '
        '${RegExp(r'[a-z_]+\.dart:\d+').firstMatch(d.toString()) == null ? '' : RegExp(r'[a-z_]+\.dart:\d+').allMatches(d.toString()).map((m) => m[0]).where((s) => s!.contains('shell') || s.contains('widgets') || s.contains('screen')).take(2).join(' ')}',
      );

      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await AuthService.setKepalaPin('123456');
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        await repo.upsertProfile(
          namaTpq:
              'TPQ Tahfidzul Quran Nurul Hidayah Al-Islamiyyah Cibiru Hilir',
          namaKepalaTpq: 'Ustadz Muhammad Abdurrahman Al-Faruqi, S.Pd.I.',
          nominalInfaqDefault: 100000,
        );
        final uId = await repo.saveUstadz(
          nama: 'Ustadzah Siti Nur Aisyah Rahmawati binti Abdullah',
          noWa: '081234567890',
        );
        var sId = 0;
        for (final n in [
          'Muhammad Zaki Abdurrahman Al-Ghifari Ramadhan',
          'Aisyah Humaira Putri Salsabila Azzahra',
        ]) {
          sId = await repo.saveSantri(
            nama: n,
            namaWali: 'Bapak Hendra Kusuma Wijaya',
            noWaWali: '081298765432',
            levelBacaan: 'Juz 30',
          );
        }
        await repo.generateTagihanBulanan(TpqRepository.currentMonthYm());
        for (final status in ['VERIFIED', 'DRAFT']) {
          await repo.recordSetoran(
            santriId: sId,
            ustadzId: uId,
            metodeBacaan: 'TAHFIDZ_BARU',
            nomorSurat: 83,
            suratAtauJilid: 'Al-Mutaffifin',
            ayatMulai: 1,
            ayatSelesai: 36,
            ayatAtauHalaman: "ayat 1-36 (Lulus Tasmi')",
            isLulusTasmi: status == 'VERIFIED',
            nilaiKelancaran: 'LANCAR',
            nilaiTajwid: 'A-',
            statusVerifikasi: status,
            pencatatNama: 'Ustadzah Siti Nur Aisyah',
          );
        }
        await repo.addKasManual(
          jenis: 'KELUAR',
          kategori: 'Mukafaah Ustadz dan Ustadzah bulan ini',
          nominal: 12500000,
          keterangan: 'Transfer ke rekening masing-masing',
        );
        await repo.saveJadwal(
          hariKe: DateTime.now().weekday,
          jamMulai: '16:00',
          jamSelesai: '17:15',
          namaKelas: 'Iqro & Tahfidz Sore Kelompok Putri',
          ruangan: 'Teras Masjid',
          ustadzUtamaId: uId,
        );

        Future<void> settle() async {
          for (var i = 0; i < 6; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 120));
          }
        }

        Future<void> open(LoginSession? session) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            QalunaApp(repo: repo, initialSession: session),
          );
          await settle();
        }

        Future<void> tapAndClose(String label, String close) async {
          final f = find.text(label);
          if (f.evaluate().isEmpty) {
            problems.add('$where: tombol "$label" tidak ditemukan');
            return;
          }
          await tester.ensureVisible(f.first);
          await settle();
          await tester.tap(f.first);
          await settle();
          if (close.isNotEmpty) {
            await tester.tap(find.text(close).last);
          } else {
            tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          }
          await settle();
        }

        where = 'login';
        await open(null);
        for (final portal in [
          'Kepala / Admin / Bendahara',
          'Ustadz / Ustadzah Penyimak',
          'Wali Santri / Orang Tua',
          'Santri Senior / Mentor Sebaya',
        ]) {
          where = 'login $portal';
          await tester.ensureVisible(find.text(portal));
          await settle();
          await tester.tap(find.text(portal));
          await settle();
          await tester.tap(find.text('Ganti Portal'));
          await settle();
        }

        where = 'kepala beranda';
        await open(const LoginSession(role: QalunaRole.kepala));
        // Regression: the top half of the gold "+" button used to ignore taps.
        final fab = find.descendant(
          of: find.byType(QalunaFigcraftBottomBar),
          matching: find.byIcon(Icons.add),
        );
        await tester.tapAt(tester.getCenter(fab) - const Offset(0, 22));
        await settle();
        expect(find.text('Tambah & Aksi Cepat'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle();

        where = 'kepala infaq';
        await tester.scrollUntilVisible(
          find.text('Tagihan Infaq & Transfer'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await settle();
        await tester.tap(find.text('Tagihan Infaq & Transfer'));
        await settle();
        await tapAndClose('Bayar Di Muka', 'Batal');
        await tapAndClose('Smart Paste & Uji QRIS', '');

        where = 'kepala santri';
        await tester.tap(find.text('Santri'));
        await settle();
        await tapAndClose('Anak', '');
        where = 'kepala kas';
        await tester.tap(find.text('Catat Kas'));
        await settle();
        await tapAndClose('Catat Kas Masuk / Keluar', 'Batal');
        await tapAndClose('Kunci PIN', 'Batal');
        where = 'kepala cadangan';
        await tester.tap(find.text('Cadangan'));
        await settle();
        await tapAndClose('Tambah Jadwal', 'Batal');
        await tapAndClose('Ekspor / Pulihkan Backup (.tpqbak AES-256)', '');
        await tapAndClose('Pengaturan QRIS, TTD Piagam & Rapor Web', 'Batal');

        Future<void> tabs(
          String role,
          LoginSession session,
          List<String> labels,
        ) async {
          await open(session);
          for (final l in labels) {
            where = '$role $l';
            await tester.tap(
              find.descendant(
                of: find.byType(NavigationBar),
                matching: find.text(l),
              ),
            );
            await settle();
          }
        }

        await tabs(
          'ustadz',
          LoginSession(
            role: QalunaRole.ustadz,
            ustadzId: uId,
            ustadzNama: 'Ustadzah Siti Nur Aisyah',
          ),
          ['Antrean', 'Absen', 'Simak', 'Pembantu', 'Murajaah'],
        );
        await tabs(
          'wali',
          LoginSession(role: QalunaRole.wali, waliSantriId: sId),
          ['Pesan WA', 'Rapor', 'Peta Juz 30', 'Bayar Infaq'],
        );
        await tabs(
          'mentor',
          const LoginSession(role: QalunaRole.mentor, mentorNama: 'Kakak Ali'),
          ['Adik Kelas', 'Simak Draf', 'Kirim Ustadz'],
        );

        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      FlutterError.onError = oldOnError;
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  testWidgets('create-PIN dialog rejects empty and mismatched PINs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await showCreatePinDialog(context, namaTpq: 'TPQ A'),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);

    await tester.enterText(fields.at(1), '1234');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('PIN wajib diisi').hitTestable(),
      findsOneWidget,
    );

    await tester.enterText(fields.at(0), '4321');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('PIN tidak sama').hitTestable(), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(fields.at(1), '4321');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(result, '4321');
  });

  test('saving one setting keeps the others', () async {
    final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
    final repo = TpqRepository(db);
    await repo.upsertProfile(
      namaTpq: 'TPQ A',
      nominalInfaqDefault: 50000,
      appLockEnabled: true,
    );
    await repo.upsertProfile(namaTpq: 'TPQ A', qrisMode: 'DINAMIS_UNIK');
    final profile = await repo.getProfile();
    expect(profile?['app_lock_enabled'], 1);
    expect(profile?['nominal_infaq_default'], 50000);
    expect(profile?['qris_mode'], 'DINAMIS_UNIK');
    await db.close();
  });
}
