import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/theme/qaluna_theme.dart';
import 'package:qaluna_tpq/ui/screens/simak/simak_page.dart';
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
    final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final name in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
      loader.addFont(File('$dir/$name').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
    final figtree = FontLoader('Figtree');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      figtree.addFont(File('assets/fonts/Figtree-$name.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await figtree.load();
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
          namaTpq: 'TPQ Tahfidzul Quran Nurul Hidayah Al-Islamiyyah Cibiru Hilir',
          namaKepalaTpq: 'Ustadz Muhammad Abdurrahman Al-Faruqi, S.Pd.I.',
          nominalInfaqDefault: 100000,
        );
        final uId = await repo.saveUstadz(
          nama: 'Ustadzah Siti Nur Aisyah Rahmawati binti Abdullah',
          noWa: '081234567890',
        );
        var sId = 0;
        for (final n in ['Muhammad Zaki Abdurrahman Al-Ghifari Ramadhan', 'Aisyah Humaira Putri Salsabila Azzahra']) {
          sId = await repo.saveSantri(
            nama: n,
            namaWali: 'Bapak Hendra Kusuma Wijaya',
            noWaWali: '081298765432',
            levelBacaan: 'Juz 30',
          );
        }
        // One santri reads the whole mushaf by page.
        final bacaQuran = await repo.saveSantri(
          nama: 'Abdullah Hasan Al-Banna Ramadhan',
          namaWali: 'Bapak Hendra Kusuma Wijaya',
          noWaWali: '081298765432',
          levelBacaan: "Al-Qur'an",
        );
        await repo.recordSetoran(
          santriId: bacaQuran,
          ustadzId: uId,
          metodeBacaan: 'TADARUS_ALQURAN',
          suratAtauJilid: "Al-Qur'an",
          ayatMulai: 440,
          ayatSelesai: 441,
          ayatAtauHalaman: 'hal. 440-441, juz 22',
          nilaiKelancaran: 'LANCAR',
          nilaiTajwid: 'A',
          pencatatNama: 'Ustadzah Siti Nur Aisyah',
        );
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
          await tester.pumpWidget(QalunaApp(repo: repo, initialSession: session));
          await settle();
        }

        Future<void> tap(String label) async {
          where = '$where > $label';
          final f = find.text(label);
          if (f.evaluate().isEmpty) {
            // Further down a list that builds its rows while scrolling.
            await tester.drag(find.byType(Scrollable).last, const Offset(0, -400), warnIfMissed: false);
            await settle();
          }
          if (f.evaluate().isEmpty) {
            problems.add('$where: tidak ditemukan');
            return;
          }
          await tester.ensureVisible(f.last);
          await settle();
          await tester.tap(find.text(label).last);
          await settle();
        }

        /// Opens a page from the current one, scrolls through it and returns.
        Future<void> page(String label) async {
          final asal = where;
          await tap(label);
          await tester.drag(find.byType(Scrollable).last, const Offset(0, -2000), warnIfMissed: false);
          await settle();
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await settle();
          where = asal;
        }

        Future<void> tab(String label) async {
          where = '${where.split(':').first}: $label';
          await tester.tap(find.descendant(of: find.byType(QalunaNavBar), matching: find.text(label)));
          await settle();
        }

        where = 'login';
        await open(null);
        for (final peran in ['Kepala TPQ', 'Ustadz atau ustadzah', 'Wali santri', 'Santri senior']) {
          where = 'login';
          await tap(peran);
          await tester.tap(find.byTooltip('Kembali'));
          await settle();
        }

        where = 'kepala';
        await open(const LoginSession(role: QalunaRole.kepala));
        await tab('Santri');
        await page('Muhammad Zaki Abdurrahman Al-Ghifari Ramadhan');
        await tab('Infaq');
        await page('Cek transfer');
        await page('Ingatkan lewat WA');
        await page('Bapak Hendra Kusuma Wijaya');
        await tab('Kas');
        await page('Catat uang');
        await tab('Lainnya');
        for (final x in ['Jadwal dan libur', 'QRIS dan tanda tangan', 'Simpan cadangan', 'Profil TPQ', 'Akun dan privasi']) {
          await page(x);
        }

        where = 'ustadz';
        await open(LoginSession(role: QalunaRole.ustadz, ustadzId: uId, ustadzNama: 'Ustadzah Siti Nur Aisyah'));
        // One santri had a setoran today, so only the other one is up.
        await tap('Mulai simak');
        expect(find.text('Pilih tajwid dulu, lalu nilainya'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle();
        await tab('Absen');
        await tap('Muhammad Zaki Abdurrahman Al-Ghifari Ramadhan');
        await tab('Murajaah');
        await page('Perbaiki');
        await tab('Periksa');
        await page('Ubah');

        where = 'wali';
        await open(LoginSession(role: QalunaRole.wali, waliSantriId: sId));
        for (final x in ['Hafalan', 'Rapor', 'Infaq']) {
          await tab(x);
        }
        where = 'wali mushaf';
        await open(LoginSession(role: QalunaRole.wali, waliSantriId: bacaQuran));
        for (final x in ['Hafalan', 'Rapor']) {
          await tab(x);
        }
        where = 'simak mushaf';
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(MaterialApp(
          theme: buildQalunaTheme(),
          home: const SimakPage(
            nama: 'Muhammad Zaki Abdurrahman Al-Ghifari Ramadhan',
            terakhir: 'Terakhir halaman 603, lancar',
            bacaan: Bacaan.mushaf(603, 604),
          ),
        ));
        await settle();
        await page('Al-Kafirun');
        await tap('Al-Kafirun');
        await tap('Per surat');
        where = 'senior';
        await open(const LoginSession(role: QalunaRole.mentor, mentorNama: 'Kakak Ali'));
        await page('Ada adik baru');
        await tab('Kirim');
        await page('Ubah');

        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      FlutterError.onError = oldOnError;
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  testWidgets('create-PIN dialog rejects empty and mismatched PINs', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showCreatePinDialog(context, namaTpq: 'TPQ A'),
          child: const Text('buka'),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);

    await tester.enterText(fields.at(1), '1234');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Isi 4 sampai 6 angka.').hitTestable(), findsOneWidget);

    await tester.enterText(fields.at(0), '4321');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('PIN-nya belum sama.').hitTestable(), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(fields.at(1), '4321');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(result, '4321');
  });

  test('saving one setting keeps the others', () async {
    final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
    final repo = TpqRepository(db);
    await repo.upsertProfile(namaTpq: 'TPQ A', nominalInfaqDefault: 50000, appLockEnabled: true);
    await repo.upsertProfile(namaTpq: 'TPQ A', qrisMode: 'DINAMIS_UNIK');
    final profile = await repo.getProfile();
    expect(profile?['app_lock_enabled'], 1);
    expect(profile?['nominal_infaq_default'], 50000);
    expect(profile?['qris_mode'], 'DINAMIS_UNIK');
    await db.close();
  });
}
