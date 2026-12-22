import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/main.dart';
import 'package:qaluna_tpq/services/cloud_sync_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Set to a folder to save a picture of every page this test opens.
const _shotDir = String.fromEnvironment('SHOT_DIR');

/// Signs in against a local stand-in for Supabase, with an account that has no
/// TPQ yet. That account used to stay on the login page.
void main() {
  sqfliteFfiInit();
  late HttpServer server;
  var membershipStatus = 200;
  var joinReply = '';

  setUpAll(() async {
    final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    Future<void> load(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(File('$dir/$f').readAsBytes().then((b) => ByteData.sublistView(b)));
      }
      await loader.load();
    }

    await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']);
    await load('MaterialIcons', ['MaterialIcons-Regular.otf']);

    final figtree = FontLoader('Figtree');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      figtree.addFont(File('assets/fonts/Figtree-$name.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await figtree.load();

    HttpOverrides.global = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      await req.drain<void>();
      final res = req.response..headers.contentType = ContentType.json;
      if (req.uri.path == '/auth/v1/token') {
        final user = {
          'id': '00000000-0000-0000-0000-000000000001',
          'aud': 'authenticated',
          'role': 'authenticated',
          'email': 'yazid@example.com',
          'app_metadata': <String, Object>{},
          'user_metadata': {'full_name': 'Yazid'},
          'created_at': '2026-01-01T00:00:00Z',
        };
        final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
        String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
        res.write(jsonEncode({
          'access_token': '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': user['id'], 'exp': exp})}.c2ln',
          'token_type': 'bearer',
          'expires_in': 3600,
          'expires_at': exp,
          'refresh_token': 'r',
          'user': user,
        }));
      } else if (req.uri.path == '/rest/v1/tpq_memberships') {
        res.statusCode = membershipStatus;
        res.write(membershipStatus == 200 ? '[]' : '{"message":"down"}');
      } else if (req.uri.path == '/rest/v1/rpc/join_tpq') {
        res.write(joinReply);
      } else {
        res.write('{}');
      }
      await res.close();
    });
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    await Supabase.initialize(
      url: 'http://127.0.0.1:${server.port}',
      anonKey: 'test',
      authOptions: const FlutterAuthClientOptions(detectSessionInUri: false, autoRefreshToken: false),
    );
    CloudSyncService.readyForTesting = true;
  });

  tearDownAll(() async {
    CloudSyncService.readyForTesting = false;
    await server.close(force: true);
  });

  for (final (size, scale) in [(const Size(360, 780), 1.0), (const Size(360, 640), 1.3)]) {
    testWidgets('account without a TPQ reaches its own page ($size, text $scale)', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      debugDisableShadows = _shotDir.isEmpty;
      await tester.runAsync(() async {
        final db = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
        final repo = TpqRepository(db);
        final root = GlobalKey();

        Future<void> until(Finder f) async {
          final clock = Stopwatch()..start();
          while (f.evaluate().isEmpty && clock.elapsed < const Duration(seconds: 10)) {
            await Future<void>.delayed(const Duration(milliseconds: 30));
            await tester.pump(const Duration(milliseconds: 100));
          }
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
          expect(f, findsWidgets);
        }

        Future<void> tap(String label) async {
          await tester.ensureVisible(find.text(label).last);
          await tester.pump();
          await tester.tap(find.text(label).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        }

        Future<void> shot(String name) async {
          if (_shotDir.isEmpty || scale != 1.0) return;
          final box = root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await box.toImage(pixelRatio: 3);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$_shotDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        }

        Future<void> launch() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(RepaintBoundary(key: root, child: QalunaApp(repo: repo)));
        }

        // Welcome page: signing in is the only way forward.
        membershipStatus = 200;
        await launch();
        await until(find.textContaining('Selamat datang'));
        expect(find.text('Kode TPQ'), findsNothing);
        expect(find.text('Daftarkan TPQ baru'), findsNothing);
        expect(find.textContaining('tanpa akun'), findsNothing);
        // Android draws the logo from the bundle; decode it before the picture.
        await precacheImage(
          const AssetImage('assets/qaluna_playstore_icon_512.png'),
          tester.element(find.byType(Scaffold).first),
        );
        await tester.pump();
        await shot('1_halaman_awal');

        // Sign in: straight to the page for accounts without a TPQ.
        await tap('Masuk dengan email');
        await tester.enterText(find.byType(TextField).at(0), 'yazid@example.com');
        await tester.enterText(find.byType(TextField).at(1), 'rahasia');
        await tap('Masuk');
        await until(find.text('Punya kode dari TPQ?'));
        expect(find.text('yazid@example.com'), findsOneWidget);
        for (final label in ['Daftarkan TPQ baru', 'Pulihkan data', 'Bantu menyimak']) {
          expect(find.text(label), findsOneWidget);
        }
        await shot('2_beranda_belum_tergabung');
        // The code is four characters after "QAL".
        await tester.enterText(find.byType(TextField).first, 'ab1');
        await tester.pump();
        expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
        await tester.enterText(find.byType(TextField).first, 'ab12');
        await tester.pump();
        await tap('Lanjut');
        await until(find.text('Gabung sebagai siapa?'));
        expect(find.text('QAL-AB12'), findsOneWidget);
        await shot('3_gabung');
        await tap('Gabung');
        expect(find.text('Tulis nomor WhatsApp dulu.'), findsOneWidget);
        await tap('Ustadz atau ustadzah');
        await tester.enterText(find.byType(TextField).last, '081234567890');
        joinReply = '{"ok":false,"error":"NOMOR_TIDAK_TERDAFTAR"}';
        await tap('Gabung');
        await until(find.textContaining('belum terdaftar'));
        // A wrong code goes back to the page where it can be corrected.
        joinReply = '{"ok":false,"error":"KODE_TIDAK_DITEMUKAN"}';
        await tap('Gabung');
        await until(find.textContaining('TPQ dengan kode QAL-AB12 tidak ditemukan'));
        await shot('4_kode_salah');
        joinReply = '{"ok":true}';
        await tap('Coba lagi');
        await until(find.text('Gabung sebagai siapa?'));
        await tester.enterText(find.byType(TextField).last, '081234567890');
        await tap('Gabung');
        await until(find.text('Punya kode dari TPQ?'));
        expect(find.text('Gabung sebagai siapa?'), findsNothing);
        await tester.enterText(find.byType(TextField).first, 'ab34');
        await tester.pump();
        await tap('Daftarkan TPQ baru');
        await until(find.text('Tentang TPQ-mu'));
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pump(const Duration(milliseconds: 500));

        // Reopened while the cloud is down: never claim there is no TPQ.
        membershipStatus = 500;
        await launch();
        await until(find.text('Coba lagi'));
        expect(find.text('Punya kode dari TPQ?'), findsNothing);
        await shot('5_gagal_memeriksa');
        membershipStatus = 200;
        await tap('Coba lagi');
        await until(find.text('Punya kode dari TPQ?'));

        await tap('Keluar');
        await until(find.text('Masuk dengan Google'));
        expect(CloudSyncService.isLoggedIn, isFalse);

        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      debugDisableShadows = true;
    });
  }
}
