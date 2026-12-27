<div align="center">

<img src="assets/playstore/icon_512x512.png" width="120" alt="Ikon QALUNA">

# QALUNA - Manajemen TPQ

**Aplikasi Android untuk mengelola TPQ, TPA, dan rumah tahfidz: setoran hafalan, absensi, infaq, kas, dan rapor wali dalam satu aplikasi.**

[![Google Play](https://img.shields.io/badge/Google_Play-Unduh-0B6B4F?logo=googleplay&logoColor=white)](https://play.google.com/store/apps/details?id=app.project.kelompok6)
![Versi](https://img.shields.io/badge/versi-1.0.2-F2B632)
![Flutter](https://img.shields.io/badge/Flutter-Dart_3.14-02569B?logo=flutter&logoColor=white)
![SQLite](https://img.shields.io/badge/SQLite-offline--first-003B57?logo=sqlite&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-opsional-3FCF8E?logo=supabase&logoColor=white)
[![Lisensi](https://img.shields.io/badge/lisensi-GPL--3.0-blue)](LICENSE)

[**Unduh di Google Play**](https://play.google.com/store/apps/details?id=app.project.kelompok6) ·
[Kebijakan Privasi](docs/PRIVACY_POLICY.md) ·
[Hapus Akun & Data](docs/DELETE_ACCOUNT.md) ·
[Dokumen PRD](docs/prd_perancangan_tpq_digital.md)

<img src="assets/playstore/feature_graphic_1024x500.png" width="800" alt="Banner QALUNA - Manajemen TPQ">

</div>

## Daftar isi

- [Tentang QALUNA](#tentang-qaluna)
- [Tampilan aplikasi](#tampilan-aplikasi)
- [Fitur](#fitur)
- [Mulai memakai](#mulai-memakai)
- [Cara kerja](#cara-kerja)
- [Menjalankan dari kode sumber](#menjalankan-dari-kode-sumber)
- [Struktur proyek](#struktur-proyek)
- [Desain UI/UX](#desain-uiux)
- [Keamanan dan privasi](#keamanan-dan-privasi)
- [Pengembang](#pengembang)
- [Lisensi](#lisensi)

## Tentang QALUNA

Banyak TPQ rumahan masih mencatat setoran di buku tulis, menagih infaq satu per satu, dan sulit mengabari orang tua tentang perkembangan hafalan anak. QALUNA menggantikan catatan itu dengan satu aplikasi.

| Masalah di TPQ | Yang dilakukan QALUNA |
|---|---|
| Buku setoran tertinggal atau hilang | Menyimpan riwayat setoran dan mengisi otomatis lanjutan ayat berikutnya |
| Sungkan dan repot menagih infaq | Membuat tagihan bulanan berkode unik dan menyiapkan pesan pengingat WhatsApp |
| Orang tua tidak tahu progres anak | Menyediakan laporan WhatsApp, rapor PDF, dan peta hafalan per surat |
| Ustadz izin mendadak, kelas kosong | Mencatat jadwal, hari libur, dan ustadz pengganti, lalu memberi peringatan kelas kosong |

Aplikasi ini gratis, tanpa iklan, dan **tetap bisa dipakai tanpa internet** setelah masuk dengan akun Google atau email.

## Tampilan aplikasi

> Nama, nomor telepon, dan nominal pada gambar adalah data contoh.

### Masuk dan pilih peran

| Selamat datang | Pilih portal peran |
|:---:|:---:|
| <img src="assets/playstore/screenshots/01_welcome_login.png" width="230" alt="Layar selamat datang dengan pilihan masuk dan daftar TPQ"> | <img src="assets/playstore/screenshots/extra/portal_peran.png" width="230" alt="Pilihan portal Kepala, Ustadz, Wali, dan Santri Senior"> |

### Kepala / Admin / Bendahara

| Beranda | Data santri | Tagihan infaq |
|:---:|:---:|:---:|
| <img src="assets/playstore/screenshots/02_kepala_beranda.png" width="230" alt="Beranda Kepala berisi ringkasan harian"> | <img src="assets/playstore/screenshots/03_kepala_data_santri.png" width="230" alt="Daftar santri dan wali"> | <img src="assets/playstore/screenshots/07_tagihan_infaq.png" width="230" alt="Daftar tagihan infaq dengan nominal unik"> |

| Buku kas | Jadwal dan cadangan |
|:---:|:---:|
| <img src="assets/playstore/screenshots/08_buku_kas.png" width="230" alt="Saldo dan riwayat buku kas TPQ"> | <img src="assets/playstore/screenshots/extra/kepala_cadangan.png" width="230" alt="Jadwal mengaji dan cadangan terenkripsi"> |

### Ustadz / Ustadzah Penyimak

| Catat setoran | Absen satu kelas | Murajaah dan koreksi |
|:---:|:---:|:---:|
| <img src="assets/playstore/screenshots/04_ustadz_simak.png" width="230" alt="Formulir catat setoran hafalan"> | <img src="assets/playstore/screenshots/extra/ustadz_absen.png" width="230" alt="Absensi cepat satu kelas"> | <img src="assets/playstore/screenshots/extra/ustadz_murajaah.png" width="230" alt="Daftar murajaah dan koreksi setoran"> |

### Wali Santri

| Laporan mengaji | Rapor | Peta Juz 30 |
|:---:|:---:|:---:|
| <img src="assets/playstore/screenshots/05_wali_laporan.png" width="230" alt="Kartu laporan mengaji anak"> | <img src="assets/playstore/screenshots/extra/wali_rapor.png" width="230" alt="Rapor santri dan riwayat setoran"> | <img src="assets/playstore/screenshots/06_wali_peta_juz30.png" width="230" alt="Peta progres 37 surat Juz 30"> |

### Santri Senior (Mentor Sebaya)

| Daftar adik kelas | Simak dan simpan draf | Kirim ke Ustadz |
|:---:|:---:|:---:|
| <img src="assets/playstore/screenshots/extra/mentor_adik_kelas.png" width="230" alt="Daftar adik kelas yang dapat disimak"> | <img src="assets/playstore/screenshots/extra/mentor_simak_draf.png" width="230" alt="Formulir simak bacaan sebagai draf"> | <img src="assets/playstore/screenshots/extra/mentor_kirim_ustadz.png" width="230" alt="Daftar draf yang siap dikirim ke Ustadz"> |

## Fitur

### Kepala / Admin / Bendahara

- **Ringkasan harian:** santri hadir, setoran hari ini, infaq lunas, dan kelas kosong.
- **Data santri dan ustadz:** input manual, pilih dari kontak HP, atau impor berkas Excel atau CSV dengan deteksi data ganda.
- **Tagihan infaq:** tagihan bulanan dengan nominal unik, tunggakan, bayar di muka, tarif subsidi, dan bebas infaq. Tagihan kakak-beradik dengan nomor wali yang sama ditandai sebagai satu keluarga.
- **Pencocokan transfer:** tempel teks mutasi bank, lalu *Smart Paste* mencari tagihan yang nominalnya cocok.
- **QRIS lembaga:** memakai QRIS statis TPQ, dengan opsi menyisipkan nominal tagihan.
- **Buku kas:** mencatat pemasukan dan belanja. Infaq yang ditandai lunas langsung masuk kas.
- **Jadwal:** jadwal mingguan, libur TPQ, dan ustadz pengganti.
- **Cadangan:** berkas terenkripsi `.tpqbak` yang dapat disimpan ke HP atau dibagikan.

### Ustadz / Ustadzah Penyimak

- **Catat setoran cepat** dengan lanjutan ayat terisi otomatis, tombol `+5 Ayat`, `+10 Ayat`, `+1 Hal`, serta nilai kelancaran dan tajwid.
- **Banyak materi:** Iqro, Ummi, Tilawati, Qiraati, Yanbu'a, tadarus, tahfidz, murajaah, doa harian, hadits, dan praktik ibadah.
- **Al-Qur'an 30 juz:** bacaan dicatat per halaman mushaf (604 halaman) atau per surat dan ayat; batas halaman dan juz dari [Tanzil](https://tanzil.net).
- **Rekam audio tasmi'** dan kirim laporan ke WhatsApp wali.
- **Absen satu kelas** dengan status hadir, izin, sakit, dan alfa.
- **Jadwal murajaah** dengan jeda 3, 7, 14, dan 30 hari.
- **Koreksi setoran:** progres surat dihitung ulang otomatis setelah setoran diubah atau dibatalkan.

### Wali Santri

- **Laporan mengaji** dan riwayat setoran anak.
- **Peta progres** 37 surat Juz 30 dan seluruh 114 surat.
- **Rapor dan piagam PDF** yang dapat dibagikan.
- **Informasi pembayaran infaq** melalui QRIS lembaga dan pesan bukti transfer ke bendahara.

### Santri Senior (Mentor Sebaya)

- **Menyimak adik kelas** dan menyimpan hasilnya sebagai draf.
- **Mengirim draf antar-HP tanpa internet** lewat berkas `.tpqdraft`. Draf baru dihitung setelah diverifikasi Ustadz.

## Mulai memakai

1. Pasang [QALUNA dari Google Play](https://play.google.com/store/apps/details?id=app.project.kelompok6).
2. Masuk dengan Google atau email, ketuk **Daftarkan TPQ Baru**, isi profil lembaga, lalu buat PIN Kepala.
3. Tambahkan santri dan ustadz.
4. Pilih cara memakainya:
   - **Satu HP bersama:** semua peran masuk dari HP yang sama, tanpa internet.
   - **Beberapa HP:** Kepala membagikan **Kode Lembaga**. Ustadz dan wali bergabung memakai kode itu serta nomor WhatsApp yang sudah didaftarkan Kepala.

> [!IMPORTANT]
> Buat cadangan `.tpqbak` secara berkala dan simpan kata sandinya. Cadangan tidak dapat dibuka tanpa kata sandi tersebut.

## Cara kerja

```mermaid
flowchart LR
    UI["Portal Kepala, Ustadz,<br/>Wali, dan Mentor"] --> Repo["TpqRepository"]
    Repo --> DB[("SQLite di HP")]
    Repo -. "jika masuk akun" .-> Sync["CloudSyncService"]
    Sync <-. "HTTPS" .-> Cloud[("Supabase")]
    DB --> Backup["Cadangan .tpqbak"]
    DB <--> Mentor["Berkas .tpqroster<br/>dan .tpqdraft"]
```

Semua data ditulis ke SQLite lebih dulu, sehingga aplikasi tetap berjalan saat internet mati. Jika pengguna masuk akun, perubahan disinkronkan ke Supabase sesuai perannya.

| Bagian | Teknologi |
|---|---|
| Aplikasi | Flutter, Dart |
| Basis data lokal | SQLite (`sqflite`), 10 tabel |
| Cloud opsional | Supabase (PostgreSQL, Auth, Row-Level Security) |
| Masuk akun | Google Sign-In atau email |
| Enkripsi cadangan | AES-256-GCM, kunci dari PBKDF2-HMAC-SHA256 |
| Rapor dan piagam | `pdf` |
| Audio dan QRIS | `record`, `qr_flutter` |

## Menjalankan dari kode sumber

**Kebutuhan:** Flutter dengan Dart 3.14 atau lebih baru, Android SDK, dan JDK 17.

```bash
git clone https://github.com/rlfian/qaluna-islamic-education-management.git
cd qaluna-islamic-education-management
flutter pub get
flutter run
```

Tanpa konfigurasi tambahan, aplikasi berjalan dalam mode offline tanpa halaman login.

<details>
<summary><b>Mengaktifkan cloud (Supabase dan Google Sign-In)</b></summary>

1. Buat proyek Supabase, lalu jalankan kedua berkas di [`supabase/migrations`](supabase/migrations) secara berurutan (`001`, kemudian `002`).
2. Aktifkan penyedia Google di Supabase Auth, lalu buat OAuth client Web dan Android di Google Cloud.
3. Salin `.env.example` menjadi `.env` dan isi nilainya:

   | Variabel | Isi |
   |---|---|
   | `SUPABASE_URL` | URL proyek Supabase |
   | `SUPABASE_ANON_KEY` | Kunci anon (publik) Supabase |
   | `GOOGLE_WEB_CLIENT_ID` | Client ID OAuth jenis Web |

4. Jalankan dengan konfigurasi tersebut:

   ```bash
   flutter run --dart-define-from-file=.env
   ```

</details>

<details>
<summary><b>Membuat rilis Android App Bundle</b></summary>

1. Salin `android/key.properties.example` menjadi `android/key.properties`, lalu isi data keystore Anda.
2. Bangun berkas rilis:

   ```bash
   flutter build appbundle --release --dart-define-from-file=.env
   ```

Hasilnya ada di `build/app/outputs/bundle/release/app-release.aab`. Panduan unggah tersedia di [`docs/PLAY_STORE_LISTING.md`](docs/PLAY_STORE_LISTING.md).

</details>

> [!WARNING]
> Jangan pernah meng-commit `.env`, `key.properties`, atau berkas keystore. Semuanya sudah dikecualikan di `.gitignore`.

**Menjalankan tes:**

```bash
flutter analyze
flutter test
```

Tes mencakup layanan inti (QRIS, WhatsApp, murajaah, cadangan, PIN), basis data, keempat peran, dan tata letak layar kecil.

## Struktur proyek

```text
lib/
├── main.dart
├── data/
│   ├── database_helper.dart
│   ├── surah_lookup.dart
│   └── models/    Model data, enum, dan ekspor model
├── services/     Repository, autentikasi, cloud, backup, PDF, QRIS, dan layanan lain
├── theme/        Tema dan token desain
└── ui/
    ├── screens/  Login, setup, dan shell empat peran
    └── widgets/  Widget dan helper UI bersama
supabase/
└── migrations/   Migrasi basis data cloud
test/             Tes model, layanan/repository/UI, dan layout layar kecil
assets/playstore/ Ikon, banner, dan tangkapan layar
design/           Berkas desain, token, dan skrip FigCraft
docs/             PRD, arsitektur, kebijakan privasi, dan panduan
```

Peta modul, aktor, dan alur data tersedia di [docs/ARSITEKTUR.md](docs/ARSITEKTUR.md).

## Desain UI/UX

Tampilan memakai tema hijau zamrud dan emas hangat. Rancangan awal terdiri dari 29 layar untuk empat peran; tampilan akhir aplikasi dapat sedikit berbeda.

<img src="design/role5_alur_semua_peran.png" width="800" alt="Peta alur terintegrasi empat peran pengguna">

<details>
<summary><b>Lihat rancangan tiap peran</b></summary>

**Kepala / Admin / Bendahara**

<img src="design/role1_kepala_admin.png" width="800" alt="Rancangan layar Kepala">

**Ustadz / Ustadzah Penyimak**

<img src="design/role2_ustadz.png" width="800" alt="Rancangan layar Ustadz">

**Wali Santri**

<img src="design/role3_wali_santri.png" width="800" alt="Rancangan layar Wali Santri">

**Santri Senior / Mentor Sebaya**

<img src="design/role4_santri_senior.png" width="800" alt="Rancangan layar Santri Senior">

</details>

<details>
<summary><b>Lihat komponen, onboarding, dan kondisi khusus</b></summary>

**Komponen dan token**

<img src="design/page0_komponen_token.png" width="800" alt="Komponen dan token desain">

**Onboarding dan formulir Kepala**

<img src="design/page6_onboarding_detail_kepala.png" width="700" alt="Rancangan onboarding dan formulir Kepala">

**Pemilih surat, koreksi, piagam, kondisi kosong, dan galat**

<img src="design/page7_sublayar_kondisi.png" width="700" alt="Rancangan sublayar dan kondisi khusus">

</details>

<details>
<summary><b>Berkas sumber desain</b></summary>

| Berkas | Isi |
|---|---|
| [`tpq_digital_ui.figcraft`](design/tpq_digital_ui.figcraft) | Dokumen FigCraft 8 halaman: 29 layar, 20 set komponen, 12 overlay, dan 6 alur prototipe |
| [`tpq_tokens.dart`](design/tpq_tokens.dart) | Token warna dan radius untuk Flutter |
| [`build_tpq_integrated.mjs`](design/scripts/build_tpq_integrated.mjs) | Membangun ulang dokumen FigCraft, token, gambar PNG, dan tautan prototipe |
| [`dump_inspect.mjs`](design/scripts/dump_inspect.mjs) | Mengekspor data inspeksi desain ke JSON |
| [`run_audit_all.py`](design/scripts/run_audit_all.py) | Menjalankan audit UI/UX pada semua halaman |

</details>

## Keamanan dan privasi

- **Data tetap di HP** selama pengguna tidak masuk akun.
- **Akses cloud dibatasi per lembaga dan peran** dengan Row-Level Security. Wali hanya dapat melihat data anaknya.
- **PIN tidak disimpan sebagai teks asli**, melainkan sebagai hash dengan salt.
- **Presensi, jadwal, PIN, dan rekaman suara** tidak dikirim ke server.
- **Izin yang diminta:** internet, mikrofon untuk rekaman tasmi', dan biometrik untuk kunci aplikasi. Tidak ada izin kontak atau lokasi.

Rincian lengkap ada di [Kebijakan Privasi](docs/PRIVACY_POLICY.md). Untuk menghapus data cloud, ikuti halaman [Hapus Akun & Data](docs/DELETE_ACCOUNT.md).

## Pengembang

Dikembangkan oleh **tim QALUNA (Kelompok 6)** dan diterbitkan di Google Play oleh **LABKOMIF UIN Bandung**.

Menemukan masalah atau punya saran? Buat [issue di GitHub](https://github.com/rlfian/qaluna-islamic-education-management/issues) atau hubungi rlfiann26@gmail.com.

## Lisensi

Copyright (C) 2026 Tim QALUNA (Kelompok 6)

QALUNA adalah perangkat lunak bebas di bawah [GNU General Public License versi 3](LICENSE). Anda boleh memakai, mempelajari, mengubah, dan menyebarkannya. Jika menyebarkan versi asli atau ubahannya, Anda wajib menyertakan kode sumbernya dengan lisensi yang sama. Perangkat lunak ini diberikan tanpa jaminan apa pun.
