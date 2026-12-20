import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/main.dart';
import 'package:qaluna_tpq/services/auth_service.dart';
import 'package:qaluna_tpq/services/backup_sync_service.dart';
import 'package:qaluna_tpq/services/contact_picker_service.dart';
import 'package:qaluna_tpq/services/report_pdf_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/ui/screens/login_screen.dart';
import 'package:record/record.dart';

/// Runs on a simulator or device with the real plugins (SQLite, storage, etc.).
/// It writes sample data, so never run it on a phone that holds real TPQ data.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('offline app works with the real plugins', (tester) async {
    final db = await DatabaseHelper.instance.database;
    final repo = TpqRepository(db);
    expect(await repo.getProfile(), isNull, reason: 'needs a fresh install');

    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(QalunaApp(repo: repo));
    await settle();
    expect(find.text('Daftarkan TPQ Baru'), findsOneWidget);

    await AuthService.setKepalaPin('246810');
    expect(await AuthService.verifyKepalaPin('246810'), isTrue);
    final docs = (await getApplicationDocumentsDirectory()).path;
    await repo.upsertProfile(
      namaTpq: 'TPQ Al-Ikhlas',
      namaKepalaTpq: 'Ust. Ahmad Fauzan',
      nominalInfaqDefault: 50000,
      qrisImagePath: Platform.isIOS ? '/old-container/Documents/qris.png' : null,
    );
    if (Platform.isIOS) {
      expect((await repo.getProfile())!['qris_image_path'], p.join(docs, 'qris.png'));
    }
    final ustadzId = await repo.saveUstadz(nama: 'Ust. Ahmad Fauzan');
    final santriId = await repo.saveSantri(
      nama: 'Ahmad Zaki',
      namaWali: 'Bpk. Hendra',
      levelBacaan: 'Juz 30',
    );
    await repo.recordSetoran(
      santriId: santriId,
      ustadzId: ustadzId,
      metodeBacaan: 'TAHFIDZ_BARU',
      nomorSurat: 78,
      suratAtauJilid: 'An-Naba',
      ayatMulai: 1,
      ayatSelesai: 5,
      ayatAtauHalaman: 'ayat 1-5',
      nilaiKelancaran: 'LANCAR',
      nilaiTajwid: 'A',
      pencatatNama: 'Ust. Ahmad Fauzan',
    );
    await repo.generateTagihanBulanan(TpqRepository.currentMonthYm());

    for (final (session, text) in [
      (const LoginSession(role: QalunaRole.kepala), 'Menu Utama Pengurus'),
      (LoginSession(role: QalunaRole.ustadz, ustadzId: ustadzId, ustadzNama: 'Ust. Ahmad Fauzan'), 'Antrean'),
      (LoginSession(role: QalunaRole.wali, waliSantriId: santriId), 'Pesan WA'),
      (const LoginSession(role: QalunaRole.mentor, mentorNama: 'Kak Salman'), 'Adik Kelas'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(QalunaApp(repo: repo, initialSession: session));
      await settle();
      expect(find.text(text), findsWidgets, reason: session.role.name);
    }

    final backup = await BackupSyncService.exportEncryptedTpqBak(db, passphrase: 'sandi-uji-123');
    final file = File(p.join((await getTemporaryDirectory()).path, 'uji.tpqbak'));
    await file.writeAsString(backup);
    await BackupSyncService.restoreEncryptedTpqBak(
      db,
      bakJsonContent: await file.readAsString(),
      passphrase: 'sandi-uji-123',
    );
    expect((await repo.listSantri()).single['nama'], 'Ahmad Zaki');

    final pdf = await ReportPdfService.buildRaporSantriPdf(
      namaTpq: 'TPQ Al-Ikhlas',
      namaKepalaTpq: 'Ust. Ahmad Fauzan',
      ttdImagePath: null,
      namaSantri: 'Ahmad Zaki',
      namaWali: 'Bpk. Hendra',
      levelBacaan: 'Juz 30',
      nilaiTajwid: 'A',
      catatanRapor: null,
      recentSetoran: await repo.listSetoran(),
      totalLulusTasmi: 0,
    );
    expect(String.fromCharCodes(pdf.take(4)), '%PDF');

    // These only need to answer; a missing native plugin throws.
    await LocalAuthentication().isDeviceSupported();
    final recorder = AudioRecorder();
    expect(await recorder.isEncoderSupported(AudioEncoder.aacLc), isTrue);
    await recorder.dispose();

    // Last, because the system picker stays open: no answer means it is showing.
    Object? pickerError;
    unawaited(ContactPickerService.pickPhone().then<void>((_) {}, onError: (Object e) => pickerError = e));
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(pickerError, isNot(isA<MissingPluginException>()));
    expect(pickerError, isNull);
  });
}
