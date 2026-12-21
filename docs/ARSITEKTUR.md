# Arsitektur Implementasi QALUNA

Dokumen ini memetakan rancangan pada [PRD](prd_perancangan_tpq_digital.md) ke berkas aplikasi yang tersedia saat ini. Ringkasan produk dan petunjuk penggunaan ada di [README](../README.md).

## Peta modul PRD ke kode

| Modul PRD | Berkas implementasi utama |
|---|---|
| 4.1 Presensi, catatan setoran, dan WhatsApp | [ustadz_shell.dart](../lib/ui/screens/ustadz_shell.dart), [tpq_repository.dart](../lib/services/tpq_repository.dart), [wa_service.dart](../lib/services/wa_service.dart), [database_helper.dart](../lib/data/database_helper.dart) |
| 4.2 Tagihan infaq, QRIS, dan kas | [kepala_shell.dart](../lib/ui/screens/kepala_shell.dart), [tpq_repository.dart](../lib/services/tpq_repository.dart), [qris_service.dart](../lib/services/qris_service.dart), [database_helper.dart](../lib/data/database_helper.dart) |
| 4.3 Rapor, murajaah, dan akses wali | [wali_shell.dart](../lib/ui/screens/wali_shell.dart), [report_pdf_service.dart](../lib/services/report_pdf_service.dart), [murajaah_service.dart](../lib/services/murajaah_service.dart), [tpq_repository.dart](../lib/services/tpq_repository.dart) |
| 4.4 Jadwal, hari libur, dan sesi pengganti | [kepala_shell.dart](../lib/ui/screens/kepala_shell.dart), [tpq_repository.dart](../lib/services/tpq_repository.dart), [database_helper.dart](../lib/data/database_helper.dart) |
| 4.5 Dashboard, onboarding, dan sertifikat | [kepala_shell.dart](../lib/ui/screens/kepala_shell.dart), [setup_wizard_screen.dart](../lib/ui/screens/setup_wizard_screen.dart), [report_pdf_service.dart](../lib/services/report_pdf_service.dart), [tpq_repository.dart](../lib/services/tpq_repository.dart) |

Pemetaan menunjukkan lokasi kode yang terkait dengan tiap modul, bukan pernyataan bahwa setiap butir kebutuhan fungsional sudah diverifikasi.

## Peta aktor ke layar

| Aktor | Layar |
|---|---|
| Kepala / Admin / Bendahara | [kepala_shell.dart](../lib/ui/screens/kepala_shell.dart) |
| Ustadz / Ustadzah | [ustadz_shell.dart](../lib/ui/screens/ustadz_shell.dart) |
| Wali Santri | [wali_shell.dart](../lib/ui/screens/wali_shell.dart) |
| Santri Senior / Mentor | [mentor_shell.dart](../lib/ui/screens/mentor_shell.dart) |

Portal masuk dan pemilihan peran ditangani [login_screen.dart](../lib/ui/screens/login_screen.dart). Router aplikasi di [main.dart](../lib/main.dart) meneruskan sesi ke shell berdasarkan peran. Setup profil TPQ dilakukan melalui [setup_wizard_screen.dart](../lib/ui/screens/setup_wizard_screen.dart).

## Lapisan data

### Database lokal

[DatabaseHelper](../lib/data/database_helper.dart) membuka SQLite menggunakan `sqflite`, mengaktifkan foreign key, membuat skema, dan mengelola peningkatan skema melalui `schemaVersion` (saat ini `2`) serta callback `onUpgrade`. Skema berisi sepuluh tabel: `tpq_profile`, `ustadz`, `santri`, `presensi_santri`, `setoran_hafalan`, `progres_surat`, `tagihan_infaq`, `jadwal_kelas`, `sesi_kelas`, dan `kas_tpq`.

### Model

Folder [lib/data/models](../lib/data/models) menyediakan model yang sepadan dengan sepuluh tabel tersebut. Model memiliki konversi data melalui `fromMap`/`toMap`; [models.dart](../lib/data/models/models.dart) mengekspor model dan [enums.dart](../lib/data/models/enums.dart) mendefinisikan enum peran dan sejumlah status.

### Repository dan layanan

- [TpqRepository](../lib/services/tpq_repository.dart) menerima koneksi `Database` dan menangani operasi lintas modul: profil, data santri/ustadz, dashboard, setoran, presensi, progres/murajaah, infaq, kas, jadwal, sesi kelas, dan impor draf mentor.
- [CloudSyncService](../lib/services/cloud_sync_service.dart) menangani autentikasi Google melalui Supabase Auth serta sinkronisasi data dengan Supabase bila dikonfigurasi.
- [BackupSyncService](../lib/services/backup_sync_service.dart) menangani ekspor/pemulihan backup `.tpqbak` dan berkas pertukaran `.tpqroster`/`.tpqdraft`.
- Layanan khusus lainnya mencakup [QrisService](../lib/services/qris_service.dart), [MurajaahService](../lib/services/murajaah_service.dart), [ReportPdfService](../lib/services/report_pdf_service.dart), [WaService](../lib/services/wa_service.dart), [AuthService](../lib/services/auth_service.dart), dan [ContactPickerService](../lib/services/contact_picker_service.dart).

## Alur data

```mermaid
flowchart LR
    UI["UI: shell Kepala, Ustadz,<br/>Wali, dan Mentor"]
    Repo["TpqRepository"]
    DB[("SQLite lokal<br/>sqflite")]
    Sync["CloudSyncService"]
    Cloud[("Supabase")]

    UI --> Repo
    Repo --> DB
    Repo -. "bila cloud dikonfigurasi" .-> Sync
    Sync <--> Cloud
    Sync -. "pull / pembaruan lokal" .-> DB
```

Operasi utama menggunakan SQLite lokal. Sinkronisasi Supabase bersifat opsional dan dijalankan ketika konfigurasi serta sesi cloud tersedia. Backup lokal ditangani terpisah oleh `BackupSyncService`.

## Utang teknis yang diketahui

### Berkas Dart besar

Jumlah baris berdasarkan berkas yang diperiksa:

| Berkas | Baris |
|---|---:|
| [kepala_shell.dart](../lib/ui/screens/kepala_shell.dart) | 2.020 |
| [tpq_repository.dart](../lib/services/tpq_repository.dart) | 1.468 |
| [login_screen.dart](../lib/ui/screens/login_screen.dart) | 1.361 |
| [ustadz_shell.dart](../lib/ui/screens/ustadz_shell.dart) | 960 |
| [cloud_sync_service.dart](../lib/services/cloud_sync_service.dart) | 850 |
| [qaluna_widgets.dart](../lib/ui/widgets/qaluna_widgets.dart) | 770 |
| [wali_shell.dart](../lib/ui/screens/wali_shell.dart) | 666 |
| [setup_wizard_screen.dart](../lib/ui/screens/setup_wizard_screen.dart) | 612 |

### Repository lintas modul

`TpqRepository` menggabungkan akses data untuk beberapa domain—mulai dari setoran dan presensi sampai infaq, kas, jadwal, sesi kelas, serta impor draf—dalam satu berkas. Operasi tiap domain belum dipisahkan ke repository yang lebih kecil.

### Map, string status, dan model bertipe

Model serta enum sudah tersedia, tetapi banyak API repository dan state layar masih menggunakan `Map<String, Object?>`, `Map<String, dynamic>`, dan daftar Map. Sejumlah nilai domain juga masih dibaca atau dibandingkan sebagai string mentah, misalnya status pembayaran dan metode bacaan. Karena itu model dan enum belum digunakan secara konsisten di seluruh alur data.

## Status implementasi vs rancangan

| Fitur rancangan | Status | Bukti file |
|---|---|---|
| Recovery Key Kertas | Belum ada alur Recovery Key yang terlihat. Tombol **Pulihkan** pada layar pemulihan meminta passphrase lalu memulihkan berkas `.tpqbak`. | [login_screen.dart](../lib/ui/screens/login_screen.dart), [backup_sync_service.dart](../lib/services/backup_sync_service.dart) |
| Google Drive AppData | Belum ada integrasi Google Drive/AppData pada implementasi aplikasi. | [pubspec.yaml](../pubspec.yaml), [backup_sync_service.dart](../lib/services/backup_sync_service.dart) |
| Sinkronisasi Supabase | Ada dan opsional: layanan melakukan push/pull data saat Supabase dikonfigurasi dan sesi akun tersedia. | [cloud_sync_service.dart](../lib/services/cloud_sync_service.dart), [main.dart](../lib/main.dart) |
| Kartu PNG dengan Canvas native / Android `PdfDocument` | Implementasi tersebut tidak teridentifikasi pada kode aplikasi. Rapor dan piagam yang tersedia dibuat menggunakan paket `pdf`. | [report_pdf_service.dart](../lib/services/report_pdf_service.dart), [pubspec.yaml](../pubspec.yaml) |
