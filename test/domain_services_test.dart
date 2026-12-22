import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/database_helper.dart';
import 'package:qaluna_tpq/data/surah_lookup.dart';
import 'package:qaluna_tpq/services/auth_service.dart';
import 'package:qaluna_tpq/services/backup_sync_service.dart';
import 'package:qaluna_tpq/services/murajaah_service.dart';
import 'package:qaluna_tpq/services/qris_service.dart';
import 'package:qaluna_tpq/services/tpq_repository.dart';
import 'package:qaluna_tpq/services/wa_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('SurahLookup & Kurikulum', () {
    test('contains all 114 surahs and 37 Juz 30 surahs', () {
      expect(SurahLookup.all.length, 114);
      expect(SurahLookup.juz30.length, 37);
      expect(SurahLookup.byNomor(78)?.nama, 'An-Naba');
      expect(SurahLookup.byNomor(78)?.jumlahAyat, 40);
      expect(SurahLookup.byNomor(114)?.nama, 'An-Nas');
    });
  });

  group('WaService', () {
    test('normalizes Indonesian phone formats to canonical 628...', () {
      expect(WaService.normalizeWaNumber('0812-3456-7890'), '6281234567890');
      expect(WaService.normalizeWaNumber('+62 813 9988 7766'), '6281399887766');
      expect(WaService.normalizeWaNumber('6285611223344'), '6285611223344');
      expect(WaService.normalizeWaNumber('81234567890'), '6281234567890');
      expect(WaService.normalizeWaNumber(''), isNull);
      expect(WaService.normalizeWaNumber('123'), isNull);
    });

    test('builds wa.me URI and combined family message', () {
      final uri = WaService.buildWaUri('6281234567890', 'Assalamualaikum');
      expect(
        uri.toString(),
        'https://wa.me/6281234567890?text=Assalamualaikum',
      );

      final famMsg = WaService.buildCombinedFamilyInfaqMessage(
        namaTpq: 'TPQ Al-Ikhlas',
        namaWali: 'Bpk. Hendra',
        periodeBulan: '2026-12',
        items: const [
          (namaSantri: 'Ahmad', nominalPokokFormatted: 'Rp100.000'),
          (namaSantri: 'Aisyah', nominalPokokFormatted: 'Rp100.000'),
        ],
        totalNominalUnikFormatted: 'Rp200.001',
      );
      expect(famMsg, contains('Ahmad'));
      expect(famMsg, contains('Aisyah'));
      expect(famMsg, contains('Rp200.001'));
    });
  });

  group('QrisService', () {
    // Valid sample static EMVCo QRIS payload (CRC computed dynamically in test helper)
    String buildSampleStaticQris() {
      const body =
          '00020101021126630011ID.DANA.WWW011893600915000012345602150000000000123450303UMI'
          '51440014ID.CO.QRIS.WWW0215ID10200000000010303UMI5204829953033605802ID'
          '5912TPQ ALIKHLAS6007BANDUNG6105401116304';
      return '$body${QrisService.crc16CcittFalse(body)}';
    }

    test('validates static QRIS and converts to dynamic QRIS with Tag 01=12 & Tag 54', () {
      final staticQris = buildSampleStaticQris();
      expect(QrisService.isValidQrisPayload(staticQris), isTrue);

      final dynamicQris = QrisService.convertStaticToDynamicQris(
        staticQris,
        1000,
      );
      expect(QrisService.isValidQrisPayload(dynamicQris), isTrue);
      expect(dynamicQris, contains('010212'));
      expect(dynamicQris, contains('54041000'));
    });

    test(
      'Smart Paste matches exact, family group, and 0.7% MDR deducted amounts',
      () {
        final candidates = [
          const TagihanMatchCandidate(
            tagihanId: 1,
            santriId: 1,
            namaSantri: 'Ahmad',
            periodeBulan: '2026-12',
            nominalQrisUnik: 100007,
          ),
          const TagihanMatchCandidate(
            tagihanId: 2,
            santriId: 2,
            namaSantri: 'Aisyah',
            periodeBulan: '2026-12',
            nominalQrisUnik: 100025,
            grupBayarKode: 25,
            combinedGroupTotal: 200025,
          ),
        ];

        final m1 = QrisService.parseBankMutationSmartPaste(
          'CR QRIS Masuk Rp 100.007 dari Bpk Budi',
          candidates,
        );
        expect(m1.length, 1);
        expect(m1.first.candidate.tagihanId, 1);
        expect(m1.first.estimatedMdrPercent, 0.0);

        // 0.7% MDR on 100007 => 99307
        final m2 = QrisService.parseBankMutationSmartPaste(
          'QRIS Settlement 99.307',
          candidates,
        );
        expect(m2.length, 1);
        expect(m2.first.candidate.tagihanId, 1);
        expect(m2.first.estimatedMdrPercent, 0.7);

        // Family combined total 200.025
        final m3 = QrisService.parseBankMutationSmartPaste(
          'TRF MASUK Rp200.025',
          candidates,
        );
        expect(m3.length, 1);
        expect(m3.first.candidate.tagihanId, 2);
        expect(m3.first.isGroupMatch, isTrue);
      },
    );
  });

  group('MurajaahService', () {
    test('computes spaced repetition intervals 3 -> 7 -> 14 -> 30', () {
      expect(MurajaahService.nextIntervalDays(0, passed: true), 3);
      expect(MurajaahService.nextIntervalDays(1, passed: true), 7);
      expect(MurajaahService.nextIntervalDays(2, passed: true), 14);
      expect(MurajaahService.nextIntervalDays(3, passed: true), 30);
      expect(MurajaahService.nextIntervalDays(5, passed: true), 30);
      expect(MurajaahService.nextIntervalDays(2, passed: false), 3);

      expect(
        MurajaahService.isMurajaahDue(
          statusHafalan: 'LULUS_TASMI',
          jadwalMurajaahBerikutnya: '2026-12-01',
          today: DateTime(2026, 12, 9),
        ),
        isTrue,
      );
    });
  });

  group('BackupSyncService', () {
    test('encrypts and restores .tpqbak with AES-256-GCM and verifies .tpqdraft checksum', () async {
      final db1 = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
      final repo1 = TpqRepository(db1);
      await repo1.loadSampleDemoData();

      final bak = await BackupSyncService.exportEncryptedTpqBak(
        db1,
        passphrase: 'amanah-tpq-2026',
      );
      expect(bak, contains('AES-256-GCM'));

      final db2 = await DatabaseHelper.openTestDatabase(databaseFactoryFfi);
      final restoredCount = await BackupSyncService.restoreEncryptedTpqBak(
        db2,
        bakJsonContent: bak,
        passphrase: 'amanah-tpq-2026',
      );
      expect(restoredCount, greaterThan(5));

      final repo2 = TpqRepository(db2);
      final profile2 = await repo2.getProfile();
      expect(profile2?['nama_tpq'], 'TPQ Al-Ikhlas');

      // .tpqdraft integrity check
      final env = BackupSyncService.buildTpqDraftEnvelope([
        {'sync_uuid': 'u1', 'santri_uuid': 's1', 'surat_atau_jilid': 'An-Nas'},
      ]);
      final parsed = BackupSyncService.parseAndVerifyTpqDraft(env);
      expect(parsed.length, 1);

      expect(
        () => BackupSyncService.parseAndVerifyTpqDraft(
          env.replaceFirst('An-Nas', 'Tampered'),
        ),
        throwsFormatException,
      );

      await db1.close();
      await db2.close();
    });
  });

  test('iOS: stored image paths follow the current app folder', () {
    const docs = '/new/Documents';
    expect(
      TpqRepository.rebaseAppFile('/old/Documents/qris.png', docs),
      endsWith('qris.png'),
    );
    expect(
      TpqRepository.rebaseAppFile('/old/Documents/qris.png', docs),
      startsWith(docs),
    );
    expect(TpqRepository.rebaseAppFile(null, docs), isNull);
    expect(TpqRepository.rebaseAppFile('', docs), '');
  });

  group('AuthService', () {
    test('hashes and verifies Kepala PIN, per-Ustadz PIN, and Mentor code securely', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await AuthService.hasKepalaPin(), isFalse);

      await AuthService.setKepalaPin('135790');
      expect(await AuthService.hasKepalaPin(), isTrue);
      expect(await AuthService.verifyKepalaPin('135790'), isTrue);
      expect(await AuthService.verifyKepalaPin('000000'), isFalse);

      await AuthService.setUstadzPin('ust-uuid-1', '2468');
      expect(await AuthService.hasUstadzPin('ust-uuid-1'), isTrue);
      expect(await AuthService.verifyUstadzPin('ust-uuid-1', '2468'), isTrue);
      expect(await AuthService.verifyUstadzPin('ust-uuid-1', '9999'), isFalse);

      await AuthService.setMentorAccessCode('MENTOR26');
      expect(await AuthService.verifyMentorAccessCode('MENTOR26'), isTrue);
      expect(await AuthService.verifyMentorAccessCode('WRONG'), isFalse);
    });
  });
}
