import 'package:flutter_test/flutter_test.dart';
import 'package:qaluna_tpq/data/models/models.dart';

void main() {
  group('Model round-trip', () {
    test('TpqProfile preserves all database columns', () {
      final map = <String, Object?>{
        'id': 1,
        'kode_tpq': 'TPQ-001',
        'nama_tpq': 'TPQ Al-Ikhlas',
        'nama_kepala_tpq': 'Ustadzah Aisyah',
        'ttd_image_path': '/sign.png',
        'alamat': 'Bandung',
        'metode_bacaan_default': 'IQRO',
        'nominal_infaq_default': 50000,
        'qris_mode': 'STATIS',
        'qris_static_payload': 'payload',
        'qris_image_path': '/qris.png',
        'template_wa_setoran': 'setoran',
        'template_wa_infaq': 'infaq',
        'audio_retention_days': 30,
        'app_lock_enabled': 0,
        'rapor_apps_script_url': 'https://example.test',
        'rapor_api_secret': 'secret',
      };
      expect(TpqProfile.fromMap(map).toMap(), map);
    });

    test('Ustadz preserves all database columns', () {
      final map = <String, Object?>{
        'id': 2,
        'uuid': 'u-1',
        'nama': 'Ustadz Ali',
        'no_wa': null,
        'spesialisasi': 'Tahfidz',
        'is_active': 1,
      };
      expect(Ustadz.fromMap(map).toMap(), map);
    });

    test('Santri preserves all database columns', () {
      final map = <String, Object?>{
        'id': 3,
        'uuid': 's-1',
        'nama': 'Zaid',
        'nama_wali': 'Umar',
        'no_wa_wali': '6281234567890',
        'level_bacaan': 'Juz 30',
        'nilai_tajwid_terakhir': 'B+',
        'catatan_rapor': null,
        'kode_akses_rapor': 'secure-token',
        'pin_rapor': null,
        'status_infaq': 'SUBSIDI',
        'nominal_infaq_khusus': 25000,
        'kode_unik_infaq': 7,
        'is_active': 1,
      };
      expect(Santri.fromMap(map).toMap(), map);
    });

    test('PresensiSantri preserves all database columns', () {
      final map = <String, Object?>{
        'id': 4,
        'santri_id': 3,
        'tanggal': '2026-12-20',
        'status': 'HADIR',
        'keterangan': null,
      };
      expect(PresensiSantri.fromMap(map).toMap(), map);
    });

    test('SetoranHafalan preserves all database columns', () {
      final map = <String, Object?>{
        'id': 5,
        'sync_uuid': 'sync-1',
        'santri_id': 3,
        'ustadz_id': 2,
        'tanggal_waktu': '2026-12-20T08:30:00',
        'metode_bacaan': 'TAHFIDZ_BARU',
        'nomor_surat': 78,
        'surat_atau_jilid': 'An-Naba',
        'ayat_mulai': 1,
        'ayat_selesai': 5,
        'ayat_atau_halaman': 'ayat 1-5',
        'is_lulus_tasmi': 0,
        'nilai_kelancaran': 'LANCAR',
        'nilai_tajwid': 'A',
        'catatan_ustadz': null,
        'audio_path': null,
        'status_verifikasi': 'VERIFIED',
        'pencatat_nama': 'Ustadz Ali',
        'wa_terkirim': 0,
      };
      expect(SetoranHafalan.fromMap(map).toMap(), map);
    });

    test('ProgresSurat preserves all database columns', () {
      final map = <String, Object?>{
        'id': 6,
        'santri_id': 3,
        'nomor_surat': 78,
        'nama_surat': 'An-Naba',
        'status_hafalan': 'PROSES',
        'ayat_tercapai': 5,
        'jumlah_ayat': 40,
        'ayat_rentang': '1-5',
        'tanggal_lulus': null,
        'terakhir_disetor': '2026-12-20',
        'interval_hari': 3,
        'jumlah_lulus_murajaah': 0,
        'jadwal_murajaah_berikutnya': null,
      };
      expect(ProgresSurat.fromMap(map).toMap(), map);
    });

    test('TagihanInfaq preserves all database columns', () {
      final map = <String, Object?>{
        'id': 7,
        'santri_id': 3,
        'periode_bulan': '2026-12',
        'nominal_pokok': 50000,
        'nominal_qris_unik': 50007,
        'grup_bayar_kode': null,
        'status_pembayaran': 'BELUM_DIKIRIM',
        'metode_bayar': null,
        'tanggal_lunas': null,
        'catatan_pembayaran': null,
      };
      expect(TagihanInfaq.fromMap(map).toMap(), map);
    });

    test('JadwalKelas preserves all database columns', () {
      final map = <String, Object?>{
        'id': 8,
        'hari_ke': 1,
        'jam_mulai': '08:00',
        'jam_selesai': '09:00',
        'nama_kelas': 'Tahfidz',
        'ruangan': 'Musholla',
        'ustadz_utama_id': 2,
        'is_active': 1,
      };
      expect(JadwalKelas.fromMap(map).toMap(), map);
    });

    test('SesiKelas preserves all database columns', () {
      final map = <String, Object?>{
        'id': 9,
        'jadwal_id': 8,
        'tanggal': '2026-12-20',
        'status_kehadiran_ustadz': 'IZIN',
        'ustadz_pengganti_id': 2,
        'catatan': 'Pengganti hadir',
      };
      expect(SesiKelas.fromMap(map).toMap(), map);
    });

    test('KasTpq preserves all database columns', () {
      final map = <String, Object?>{
        'id': 10,
        'tanggal': '2026-12-20',
        'jenis': 'MASUK',
        'kategori': 'Infaq Bulanan',
        'nominal': 50000,
        'keterangan': null,
        'tagihan_infaq_id': 7,
        'created_at': '2026-12-20T08:30:00',
      };
      expect(KasTpq.fromMap(map).toMap(), map);
    });
  });

  group('Enum database values', () {
    test('all roles round-trip and unknown values are safe', () {
      for (final role in QalunaRole.values) {
        expect(QalunaRole.fromDb(role.toDb), role);
      }
      expect(QalunaRole.fromDb(null), QalunaRole.unknown);
      expect(QalunaRole.fromDb('other'), QalunaRole.unknown);
    });

    test('all attendance statuses round-trip and unknown values are safe', () {
      for (final status in StatusPresensi.values) {
        expect(StatusPresensi.fromDb(status.toDb), status);
      }
      expect(StatusPresensi.fromDb(null), StatusPresensi.unknown);
      expect(StatusPresensi.fromDb('other'), StatusPresensi.unknown);
    });

    test('all setoran verification statuses round-trip', () {
      for (final status in StatusVerifikasiSetoran.values) {
        expect(StatusVerifikasiSetoran.fromDb(status.toDb), status);
      }
      expect(
        StatusVerifikasiSetoran.fromDb(null),
        StatusVerifikasiSetoran.unknown,
      );
      expect(
        StatusVerifikasiSetoran.fromDb('other'),
        StatusVerifikasiSetoran.unknown,
      );
    });

    test('all hafalan statuses round-trip', () {
      for (final status in StatusHafalan.values) {
        expect(StatusHafalan.fromDb(status.toDb), status);
      }
      expect(StatusHafalan.fromDb(null), StatusHafalan.unknown);
      expect(StatusHafalan.fromDb('other'), StatusHafalan.unknown);
    });

    test('all payment statuses round-trip', () {
      for (final status in StatusPembayaran.values) {
        expect(StatusPembayaran.fromDb(status.toDb), status);
      }
      expect(StatusPembayaran.fromDb(null), StatusPembayaran.unknown);
      expect(StatusPembayaran.fromDb('other'), StatusPembayaran.unknown);
    });

    test('all teacher session statuses round-trip', () {
      for (final status in StatusKehadiranUstadz.values) {
        expect(StatusKehadiranUstadz.fromDb(status.toDb), status);
      }
      expect(StatusKehadiranUstadz.fromDb(null), StatusKehadiranUstadz.unknown);
      expect(
        StatusKehadiranUstadz.fromDb('other'),
        StatusKehadiranUstadz.unknown,
      );
    });

    test('all infaq statuses round-trip', () {
      for (final status in StatusInfaq.values) {
        expect(StatusInfaq.fromDb(status.toDb), status);
      }
      expect(StatusInfaq.fromDb(null), StatusInfaq.unknown);
      expect(StatusInfaq.fromDb('other'), StatusInfaq.unknown);
    });

    test('all cash types round-trip', () {
      for (final jenis in JenisKas.values) {
        expect(JenisKas.fromDb(jenis.toDb), jenis);
      }
      expect(JenisKas.fromDb(null), JenisKas.unknown);
      expect(JenisKas.fromDb('other'), JenisKas.unknown);
    });
  });
}
