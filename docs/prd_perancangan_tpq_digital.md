# PRD & Dokumen Perancangan Sistem: TPQ Digital (Zero-Cost & Play Store Ready Edition)

**Nama Produk:** TPQ Digital — Sistem Manajemen TPQ Rumahan & Tahfidz  
**Target Platform:** Android (Google Play Store), Rapor PDF/PNG Bawaan, & Web Rapor Opsional (*Zero-Cost Hosting*)  
**Model Monetisasi:** 100% Gratis Selamanya, Tanpa Iklan, Tanpa Langganan (*Zero-Server Cost Architecture*)  
**Versi Dokumen:** 2.2 (Production Blueprint — Zero-Cost, Recomputable State, Family Billing, Play Signing & Offline Sync)

---

## 1. Latar Belakang & Masalah Utama

Berdasarkan studi kasus operasional **TPQ Al-Ikhlas (TPQ Rumahan)** dan analisis kebutuhan masyarakat, ribuan TPQ rumahan, musholla, dan rumah tahfidz skala kecil–menengah (10–100+ santri) mengalami empat kendala operasional harian:

1. **Buku Setoran Fisik Sering Tertinggal atau Hilang:** Pencatatan bacaan dan hafalan (Iqro, Ummi, Tilawati, Qiroati, Yanbu'a, Tadarus Al-Qur'an, Tahfidz, Doa Harian, Hadits, maupun Praktik Ibadah) masih ditulis tangan di buku santri. Ketika buku tertinggal, ustadz kesulitan melacak batas ayat/halaman terakhir dan orang tua tidak menerima kabar perkembangan harian anak.
2. **Rasa Sungkan & Repot Menagih Infaq Bulanan:** Pengurus TPQ harus mengingatkan infaq syahriah satu per satu kepada orang tua setiap awal bulan (termasuk menggabungkan tagihan untuk santri kakak-beradik, mencatat tunggakan/bayar di muka, mengecualikan santri yatim/beasiswa) dan mencatat kas masuk-keluar operasional secara manual.
3. **Orang Tua Tidak Mengetahui Progres Hafalan Anak:** Wali santri sering tidak tahu anaknya sudah mencapai jilid/juz berapa, surat apa saja di Juz 30 yang sudah lulus *tasmi'*, serta bagian tajwid atau surat mana yang harus diulang (*murajaah*) di rumah.
4. **Ustadz Izin Mendadak & Hari Libur Tidak Tercatat Terpusat:** Tidak ada kalender jadwal terpusat yang memisahkan jadwal rutin mingguan, catatan izin/pengganti per tanggal, dan hari libur TPQ sehingga kelas kosong sering luput ditangani.

---

## 2. Analisis Kompetitor & Posisi Produk di Google Play Store

Aplikasi manajemen tahfidz dan TPQ yang sudah ada di Google Play Store maupun repositori *open-source* umumnya hanya menyelesaikan sebagian masalah, terikat pada satu lembaga, atau membutuhkan biaya server bulanan:

| Referensi Aplikasi | Keunggulan Utama | Celah / Keterbatasan Saat Ini | Solusi "Zero-Cost" TPQ Digital v2.2 |
| :--- | :--- | :--- | :--- |
| [Ruang Santri](https://play.google.com/store/apps/details?id=com.ruangsantri.app&hl=id) | Pencatatan setoran cepat (Juz, Surat, Ayat, nilai Lancar/Cukup/Ulang, dan evaluasi tajwid/makhraj). | Belum memiliki sistem tagihan infaq kode unik, kas sederhana, dan jadwal pengganti ustadz. | Menggabungkan presensi batch/auto, setoran auto-prefill < 10 detik, rapor PDF/PNG, jadwal sesi ustadz pengganti, infaq gabungan keluarga, dan buku kas TPQ. |
| [Tahfizh Pro](https://play.google.com/store/apps/details?id=com.solocodestudio.tahfizhpro&hl=id) | Memiliki kode akses orang tua via WhatsApp sekali ketuk dan fitur Mentor Teman Sebaya. | Membutuhkan koneksi ke server terpusat untuk sinkronisasi akun lembaga. | Arsitektur *Offline-First* (SQLite lokal) + paket sinkronisasi UUID `.tpqroster`/`.tpqdraft` untuk Mentor Sebaya + backup terenkripsi `.tpqbak` lokal & Google Drive TPQ (server Rp0). |
| [Catatan Hapalan Al Qur'an](https://play.google.com/store/apps/details?id=com.catatanhapalan.kamu&hl=id) | 100% menyimpan data secara lokal di perangkat tanpa mengirim data sensitif ke server luar. | Dirancang untuk penggunaan individu, belum mendukung manajemen multi-santri dan laporan WA ke orang tua. | Mendukung multi-santri, multi-ustadz, multi-metode bacaan (termasuk tadarus & doa harian), serta generator pesan/kartu laporan WhatsApp instan. |
| [TPQ Imam Syafi'i Android](https://github.com/iqbaleff214/tpq-imam-syafii-android) | Proyek *open-source* berbasis Flutter/Dart untuk presensi dan hasil belajar santri TPQ. | Masih terikat pada backend spesifik instansi dan belum memiliki otomasi WA/infaq. | Aplikasi universal dengan *Quick Setup Wizard* & impor CSV/Kontak HP (normalisasi `628...`) agar siap pakai dalam 2 menit tanpa setup server. |
| [TPQ Khairul Qur'an PWA](https://tpqkhairulquran.com/panduan-wali) | Memiliki grafik setoran visual, buku penghubung digital dua arah, dan notifikasi WA/email. | Berbasis web khusus satu lembaga, belum tersedia sebagai aplikasi gratis universal di Play Store. | Menyediakan Rapor PDF/PNG privat siap kirim WA + opsi Rapor Web gratis via template *Make a Copy* Google Apps Script (Sheet privat, fragment `#token=...`). |

Filosofi pengembangan mengadopsi praktik baik aplikasi *open-source* [ImageToolbox](https://github.com/T8RIN/ImageToolbox) dan direktori [Verified Open-Source Android Apps](https://github.com/2113apps/verified-android-apps): fitur lengkap, bebas iklan, berjalan *on-device*, dan aman secara privasi maupun kebijakan Play Store.

---

## 3. Pengguna Target, Model Perangkat & Aktor Sistem

### 3.1 Model Perangkat Operasional (Zero-Cost)
Untuk menjaga biaya operasional **Rp0** tanpa konflik penimpaan database SQLite dan tanpa bentrok ID lokal, sistem mendukung dua pola operasional resmi:
1. **Mode Perangkat Pusat TPQ (Bawaan — Direkomendasikan):** Satu HP operasional TPQ memegang database SQLite utama untuk seluruh kelas. Paling sederhana, zero-conflict, dan 100% offline.
2. **Mode Multi-Perangkat *Offline Relay* Berbasis UUID (Opsional untuk Mentor Sebaya / Ustadz Pendamping):**
   * HP Ustadz Utama mengekspor berkas **`.tpqroster`** (daftar santri & ustadz lengkap beserta `uuid` global dan `schema_version`) ke HP Mentor/Ustadz pendamping agar referensi santri identik.
   * Mentor menyimak secara offline dan mencatat draf (`status_verifikasi = 'DRAFT'`), lalu mengirim berkas ringkas **`.tpqdraft`** (JSON tervalidasi berisi `sync_uuid`, `santri_uuid`, `ustadz_uuid`, dan *checksum* integritas) via Quick Share / Bluetooth / WhatsApp ke HP Ustadz Utama untuk diimpor secara idempoten.
   * **Penanganan Santri Baru di HP Mentor:** Jika ada santri baru yang belum masuk `.tpqroster`, Mentor tetap dapat membuat entri sementara dengan `santri_uuid` baru (`is_new_santri = true`) di `.tpqdraft`. Saat diimpor di HP Ustadz Utama, aplikasi menampilkan dialog konfirmasi *"Buat Santri Baru"* atau *"Gabungkan ke Santri yang Sudah Ada"*.

### 3.2 Aktor Sistem (User Personas)

| Aktor / Peran | Karakteristik Pengguna | Kebutuhan Utama di Aplikasi |
| :--- | :--- | :--- |
| **Kepala / Admin / Bendahara TPQ** | Mengelola 10–100+ santri di rumah, teras masjid, atau musholla dengan anggaran operasional terbatas. | Melihat dashboard harian, mengelola infaq & kas sederhana (dilindungi PIN/Biometrik opsional), mengatur jadwal & libur TPQ, serta mencadangkan data terenkripsi (`.tpqbak`). |
| **Ustadz / Ustadzah Penyimak** | Menyimak antrean setoran santri setiap sore (pukul 16.00–17.30) dengan cepat menggunakan satu tangan. | Mencatat bacaan/surat dengan *auto-prefill* lanjutan kemarin, mengoreksi/batalkan setoran jika salah pencet, otomatis terabsen hadir, dan mengirim laporan ke WA orang tua dalam 1 ketuk. |
| **Wali Santri / Orang Tua** | Ingin memantau perkembangan mengaji anak tanpa harus menginstal aplikasi baru atau mengingat *password*. | Menerima pesan WhatsApp harian setelah setoran, membuka Rapor PDF/PNG atau tautan Rapor Web bertoken (opsional), dan membayar infaq tepat nominal. |
| **Santri Senior (Mentor Sebaya)** | Santri tingkat Al-Qur'an yang membantu menyimak bacaan dasar/doa adik kelasnya. | Mencatat draf setoran (`DRAFT`) langsung di HP TPQ atau melalui `.tpqdraft` berbasis `.tpqroster` untuk diverifikasi ustadz utama. |

---

## 4. Spesifikasi Kebutuhan Fungsional (Functional Requirements)

### 4.1 Modul 1: Presensi, Catatan Setoran & Notifikasi WhatsApp (Rp0)
* **FR-01 (Input Setoran Cepat < 10 Detik, *Auto-Prefill*, Kurikulum Lengkap & Rekomputasi):**
  * **Auto-Prefill Lanjutan Terakhir:** Saat nama santri dipilih, form otomatis terisi `metode_bacaan`, jilid/surat terakhir, serta `ayat_mulai` (`ayat_selesai + 1`) atau halaman berikutnya dari riwayat `VERIFIED` terakhir, lengkap dengan tombol cepat (`+5 ayat`, `+10 ayat`, `+1 halaman`) dan chip nilai 1-ketuk.
  * **Kurikulum Lengkap & Tadarus Terpisah:** Mendukung `IQRO`, `UMMI`, `TILAWATI`, `QIRAATI`, `YANBUA`, `TADARUS_ALQURAN` (membaca mushaf *bin-nazhar* per Juz/halaman tanpa mencemari peta hafalan), `TAHFIDZ_BARU`, `MURAJAAH`, `DOA_HARIAN`, `HADITS`, dan `PRAKTIK_IBADAH`.
  * **Lookup 114 Surat & Aturan Status Hafalan:** Lookup statis 114 surat menyimpan `nomor_surat`, `nama_surat`, `jumlah_ayat`, `juz_awal`, dan `juz_akhir`. Pada setoran `TAHFIDZ_BARU`, form menyediakan toggle eksplisit **"Lulus Tasmi' Penuh Surat Ini"** (`is_lulus_tasmi`) untuk menaikkan status `progres_surat` dari `PROSES` ke `LULUS_TASMI` secara akurat.
  * **Koreksi / *Undo* Setoran & Rekomputasi Deterministik:** Tersedia aksi edit/hapus setoran (termasuk tombol cepat *"Edit / Batalkan Setoran Terakhir"*). Setiap perubahan atau penghapusan pada `setoran_hafalan` memicu rekomputasi ulang status `progres_surat` dan `nilai_tajwid_terakhir` santri berdasarkan histori `VERIFIED` yang tersisa agar data tidak pernah korup.
  * **Auto-Presensi & *Batch Attendance*:** Menyimpan setoran hari itu otomatis menandai santri `HADIR` di `presensi_santri`. Untuk kelas klasikal tanpa setor individu, tersedia layar **Absen Cepat 1 Kelas** (semua default `HADIR`, tinggal ketuk yang `IZIN`/`SAKIT`/`ALFA`).
* **FR-01b (Sinkronisasi Roster & Verifikasi Mentor Sebaya):**
  * Admin mengekspor `.tpqroster` ke perangkat mentor; mentor mengekspor `.tpqdraft` ber-`santri_uuid` dan `sync_uuid` (termasuk draf santri baru sementara bila belum ada di roster).
  * Ustadz utama meninjau draf lalu menekan **Verifikasi** (`VERIFIED`) untuk memperbarui `progres_surat` dan mengirim laporan wali, atau **Tolak/Revisi** (`REJECTED`).
* **FR-02 (Pengiriman WhatsApp Dua Jalur, Normalisasi Nomor & Template Kustom — Rp0):**
  * **Normalisasi Nomor WA Otomatis:** Seluruh nomor HP dari input manual, Kontak HP, maupun Import CSV (`0812...`, `+62 812-...`) wajib dinormalisasi menjadi format baku `628...` (tanpa tanda `+`, spasi, atau strip) agar URL `wa.me` tidak gagal.
  * **Template Kustom:** Pengurus dapat menyesuaikan teks pengantar/penutup WA di `tpq_profile` dengan placeholder (`{nama_santri}`, `{materi}`, `{nilai}`, `{catatan}`, `{nominal_unik}`).
  * **Jalur Cepat Harian (`wa.me` — 1 Ketuk):** Tombol utama **Kirim Laporan (WA)** membuka langsung chat WA wali (`https://wa.me/628...?text=...`) tanpa memilih kontak ulang.
  * **Jalur Media & Rapor (`Intent.ACTION_SEND` + `FileProvider`):** Tombol terpisah **Bagikan Kartu/Media** untuk mengirim Kartu PNG, audio `.m4a`, atau Rapor PDF (teks laporan otomatis disalin ke *clipboard* agar siap tempel setelah memilih kontak wali).
* **FR-03 (Rekam Suara Tasmi' 15–20 Detik & Retensi Penyimpanan):**
  * Merekam klip `.m4a` (AAC-LC ~32 kbps mono, ukuran `< 100 KB`) lewat `MediaRecorder` native Android (tanpa FFmpeg), dibagikan lewat `Intent.ACTION_SEND`.
  * **Pembersihan Otomatis Storage:** Berkas `.m4a` lokal yang berstatus `wa_terkirim = 1` dan melewati `audio_retention_days` (default `30 hari`) dibersihkan otomatis dari storage (dan `audio_path` di-set `NULL`) tanpa menghapus catatan setoran di SQLite.

### 4.2 Modul 2: Tagihan Infaq, QRIS Fleksibel, Kas TPQ & Rekonsiliasi Aman Play Store
* **FR-04 (Generator Tagihan Bulanan, Tunggakan, Bayar Di Muka & Gabungan Keluarga):**
  * Membuat tagihan bulanan untuk santri aktif `REGULER` atau `SUBSIDI` dan melewati `BEBAS_INFAQ`, dengan `UNIQUE(santri_id, periode_bulan)`.
  * Mendukung **Daftar Tunggakan Lintas Bulan**, pencatatan **Bayar Di Muka** (generate tagihan beberapa bulan ke depan), serta pilihan saat mendaftarkan **santri baru di tengah bulan** (*Tagih Bulan Ini* atau *Mulai Bulan Depan*).
  * **Tagihan Gabungan Wali:** Kakak-beradik dengan `no_wa_wali` ter-normalisasi yang sama dapat dikirimkan 1 pesan pengingat gabungan berisi rincian per anak plus **1 total nominal unik gabungan** (`grup_bayar_kode`) menggunakan kode unik santri pertama di grup wali tersebut.
* **FR-05 (QRIS Statis Aman & Mode QRIS Nominal Unik Teruji):**
  * Kode unik `1–999` (`kode_unik_infaq`). Saat santri dinonaktifkan (`is_active = 0`), `kode_unik_infaq` otomatis dilepas (`NULL`) agar dapat dipakai santri baru tanpa mengganggu arsip `tagihan_infaq`.
  * Dua mode QRIS:
    1. **Mode QRIS Statis Asli (Default Aman):** Membagikan gambar QRIS statis TPQ + teks instruksi nominal unik (`Rp100.007`).
    2. **Mode QRIS Dinamis Lokal (EMVCo Tag 01/54 + `CRC-16/CCITT-FALSE`):** Hanya aktif setelah admin sukses melakukan **"Uji Pindai Mandiri Rp1.000"** pada aplikasi m-banking/e-wallet TPQ sendiri.
* **FR-06 (Verifikasi Pembayaran 1-Ketuk & *Smart Paste* Mutasi — Tanpa `NotificationListenerService`):**
  * **Bebas `NotificationListenerService`** agar patuh penuh terhadap kebijakan Play Store.
  * Bendahara memakai **Pencarian 3-Digit + Tombol `LUNAS` 1-Ketuk** atau ***Smart Paste* Mutasi** dari *clipboard* (parser mencocokkan nominal unik satuan maupun gabungan keluarga `grup_bayar_kode`, serta mendeteksi kandidat potongan MDR 0%, 0.3%, 0.7% untuk dikonfirmasi bendahara).
* **FR-06b (Buku Kas Sederhana TPQ, Sinkronisasi Pembatalan & *App Lock*):**
  * Mencatat pemasukan non-infaq (donasi/kotak amal/wakaf) dan pengeluaran operasional pada tabel `kas_tpq`, serta otomatis membuat baris pemasukan kas saat `tagihan_infaq` ditandai `LUNAS`.
  * **Pembatalan `LUNAS` Sinkron:** Jika bendahara membatalkan status `LUNAS` (mis. salah pencet santri), baris `kas_tpq` dengan `tagihan_infaq_id` terkait otomatis dihapus dalam satu transaksi SQLite agar saldo kas selalu sinkron.
  * Tab Keuangan/Infaq dan Pengaturan dilindungi **PIN/Biometrik OS opsional** (`app_lock_enabled`).

### 4.3 Modul 3: Rapor Hafalan, Algoritma Murajaah & Akses Wali Aman Privasi
* **FR-07 (Rapor PDF & Kartu PNG Offline-First):** Jalur distribusi utama berupa Kartu PNG ringkas dan Rapor PDF lengkap (termasuk progres tadarus/doa harian dan tanda tangan kepala TPQ bila diset).
* **FR-08 (Peta Visual 37 Surat Juz 30 & 114 Surat):** Matriks surat: hijau (`LULUS_TASMI`), kuning (`PROSES`), merah muda (lulus tetapi jatuh tempo wajib *murajaah*).
* **FR-09 (Algoritma *Spaced Repetition Murajaah*):** Mengelola interval `3`, `7`, `14`, dan `30` hari berdasarkan `terakhir_disetor` dan `jumlah_lulus_murajaah` untuk menyusun antrean *"Wajib Murajaah Hari Ini"*.
* **FR-10 (Rapor Web Opsional *Power-User*, Privat & Anti-Crawler via Google Apps Script):**
  * Fitur opsional khusus pengurus yang ingin menyediakan web rapor tanpa sewa hosting. Disediakan **tautan 1-klik *"Make a Copy"* Template Google Sheet** yang sudah tertanam script sehingga admin tidak perlu menyalin kode manual.
  * Google Sheet tetap **Privat**. Tautan wali membawa token acak ≥ **16 karakter** di **URL fragment (`#token=...`)** (+ `pin_rapor` 4 digit opsional). Halaman web PWA mendukung **HTTP `302` redirect** khas Apps Script dan **caching `localStorage`** agar refresh berulang wali tidak memboroskan kuota harian GAS. Tersedia tombol **Putar / Cabut Token**.

### 4.4 Modul 4: Jadwal Mingguan, Hari Libur TPQ & Log Sesi Pengganti
* **FR-11 (Master Jadwal Mingguan):** Template slot rutin mingguan (`hari_ke`, `jam_mulai`, `jam_selesai`, `nama_kelas`, `ruangan`, `ustadz_utama_id`).
* **FR-12 (Sesi Harian, Hari Libur Global & Penugasan Pengganti):**
  * Status `HADIR`, `IZIN`, `LIBUR` dan `ustadz_pengganti_id` dicatat per tanggal pada `sesi_kelas`.
  * Tersedia tombol **"Tandai Hari Ini Libur TPQ"** (untuk tanggal merah / libur Ramadhan) yang langsung menandai seluruh sesi tanggal tersebut menjadi `LIBUR`, mencegah peringatan kelas kosong dan angka bolos palsu di dashboard.
  * Jika `IZIN` tanpa pengganti, dashboard memunculkan peringatan `⚠️ <Jam> <Kelas> belum ada ustadz` dengan tombol 1-ketuk tunjuk pengganti + kirim `wa.me`.

### 4.5 Modul 5: Dashboard, Onboarding 2 Menit & Sertifikat
* **FR-13 (Dashboard Harian Real-Time):** 4 KPI berbasis kueri langsung: `Santri hadir` (atau banner *Hari Libur TPQ* jika seluruh sesi hari itu `LIBUR`), `Setoran hari ini` (+ indikator `DRAFT`), `Infaq lunas`, dan `Kelas kosong`.
* **FR-14 (Generator Sertifikat Khatam PDF):** Menghasilkan piagam PDF lokal dengan `nama_tpq`, `nama_kepala_tpq`, dan gambar tanda tangan/stempel PNG (`ttd_image_path`) bila diunggah.
* **FR-15 (*Quick Setup Wizard* 2 Menit & Impor Massal Santri):** Alur 3 langkah (Profil TPQ & Metode → Tambah Santri → Pengaturan Infaq/QRIS opsional), mendukung **Import CSV** (format `nama,nama_wali,no_wa_wali,level_bacaan,status_infaq` dengan deteksi duplikat & normalisasi nomor WA), **Pilih Kontak HP**, serta *"Muat Data Contoh"*.

---

## 5. Perancangan Basis Data & ERD (SQLite Offline-First)

Sistem menggunakan basis data lokal **SQLite** melalui paket `sqflite` pada Flutter. `DatabaseHelper` mengaktifkan `PRAGMA foreign_keys = ON` dan mengelola versi skema melalui `schemaVersion` pada `openDatabase` serta callback `onUpgrade` (versi saat ini: `2`).

### 5.1 Pemetaan Relasi Antar Entitas (ERD Cardinality)
* `tpq_profile` adalah **konfigurasi singleton** (`id = 1 CHECK (id = 1)`).
* `santri` `1 : N` `presensi_santri`, `setoran_hafalan`, `progres_surat` (*lazy-insert*), dan `tagihan_infaq`.
* `ustadz` `1 : N` `setoran_hafalan`, `jadwal_kelas` (`ustadz_utama_id`), dan `sesi_kelas` (`ustadz_pengganti_id`).
* `jadwal_kelas` `1 : N` `sesi_kelas`.
* `tagihan_infaq` `1 : 0..1` `kas_tpq` (dibuat otomatis saat `LUNAS` dan dihapus transaksional bila `LUNAS` dibatalkan; transaksi kas non-infaq berdiri mandiri dengan `tagihan_infaq_id = NULL`).

### 5.2 Spesifikasi Skema Tabel Database (10 Tabel)

#### Tabel 1: `tpq_profile` (Konfigurasi Singleton Lembaga)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY CHECK (id = 1)` | Kunci tunggal profil TPQ (`1`). |
| `nama_tpq` | `TEXT` | `NOT NULL` | Nama TPQ (contoh: `TPQ Al-Ikhlas`). |
| `nama_kepala_tpq` | `TEXT` | `NULLABLE` | Nama kepala TPQ pada rapor & sertifikat PDF. |
| `ttd_image_path` | `TEXT` | `NULLABLE` | Path lokal gambar PNG tanda tangan/stempel kepala TPQ. |
| `alamat` | `TEXT` | `NULLABLE` | Alamat atau lokasi TPQ Rumahan. |
| `metode_bacaan_default` | `TEXT` | `NOT NULL DEFAULT 'IQRO'` | `IQRO`, `UMMI`, `TILAWATI`, `QIRAATI`, `YANBUA`, `LAINNYA`. |
| `nominal_infaq_default` | `INTEGER` | `NOT NULL DEFAULT 0` | Nominal infaq bulanan standar (Rupiah). |
| `qris_mode` | `TEXT` | `NOT NULL DEFAULT 'STATIS'` | `STATIS` atau `DINAMIS_UNIK`. |
| `qris_static_payload` | `TEXT` | `NULLABLE` | String EMVCo QRIS statis TPQ. |
| `qris_image_path` | `TEXT` | `NULLABLE` | Path lokal gambar QRIS statis TPQ. |
| `template_wa_setoran` | `TEXT` | `NULLABLE` | Template pesan WA laporan setoran kustom. |
| `template_wa_infaq` | `TEXT` | `NULLABLE` | Template pesan WA pengingat infaq kustom. |
| `audio_retention_days` | `INTEGER` | `NOT NULL DEFAULT 30` | Batas hari penyimpanan `.m4a` lokal setelah terkirim. |
| `app_lock_enabled` | `INTEGER` | `NOT NULL DEFAULT 0` | Kunci PIN/Biometrik pada menu Keuangan & Pengaturan (`0`/`1`). |
| `rapor_apps_script_url` | `TEXT` | `NULLABLE` | URL Google Apps Script Web App milik TPQ (opsional). |
| `rapor_api_secret` | `TEXT` | `NULLABLE` | Secret sinkronisasi ke Apps Script TPQ. |

#### Tabel 2: `ustadz` (Data Pengajar)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID lokal ustadz. |
| `uuid` | `TEXT` | `UNIQUE NOT NULL` | UUID global untuk sinkronisasi `.tpqroster`/`.tpqdraft`. |
| `nama` | `TEXT` | `NOT NULL` | Nama ustadz/ustadzah. |
| `no_wa` | `TEXT` | `NULLABLE` | Nomor WA ternormalisasi format `628...`. |
| `spesialisasi` | `TEXT` | `NULLABLE` | Fokus pengajaran (`Iqro`, `Tahfidz`, `Doa Harian`). |
| `is_active` | `INTEGER` | `NOT NULL DEFAULT 1` | Soft-delete (`1` = Aktif, `0` = Nonaktif). |

#### Tabel 3: `santri` (Data Santri & Wali)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID lokal santri. |
| `uuid` | `TEXT` | `UNIQUE NOT NULL` | UUID global untuk referensi akurat pada impor `.tpqdraft`. |
| `nama` | `TEXT` | `NOT NULL` | Nama lengkap/panggilan santri. |
| `nama_wali` | `TEXT` | `NOT NULL` | Nama Ayah/Bunda/Wali santri. |
| `no_wa_wali` | `TEXT` | `NULLABLE` | Nomor WA wali ternormalisasi (`628...`), boleh kosong saat awal daftar. |
| `level_bacaan` | `TEXT` | `NOT NULL` | Level bacaan saat ini (contoh: `Iqro jilid 5`, `Al-Qur'an Juz 3`). |
| `nilai_tajwid_terakhir` | `TEXT` | `NOT NULL DEFAULT 'B+'` | Nilai tajwid terbaru (`A`, `A-`, `B+`, `B`, `C`), otomatis direkomputasi bila histori berubah. |
| `catatan_rapor` | `TEXT` | `NULLABLE` | Catatan evaluasi terakhir ustadz. |
| `kode_akses_rapor` | `TEXT` | `UNIQUE NOT NULL` | Token acak aman minimal 16 karakter (dapat diputar/cabut). |
| `pin_rapor` | `TEXT` | `NULLABLE` | PIN 4 digit opsional untuk verifikasi rapor web. |
| `status_infaq` | `TEXT` | `NOT NULL DEFAULT 'REGULER'` | `REGULER`, `SUBSIDI`, atau `BEBAS_INFAQ`. |
| `nominal_infaq_khusus` | `INTEGER` | `NULLABLE` | Nominal khusus jika `SUBSIDI`. |
| `kode_unik_infaq` | `INTEGER` | `UNIQUE NULLABLE` | Angka `1–999`; otomatis `NULL` bila `BEBAS_INFAQ` atau `is_active = 0`. |
| `is_active` | `INTEGER` | `NOT NULL DEFAULT 1` | Soft-delete (`1` = Aktif, `0` = Lulus/Keluar). |

#### Tabel 4: `presensi_santri` (Absensi Harian Santri)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID presensi. |
| `santri_id` | `INTEGER` | `NOT NULL REFERENCES santri(id)` | ID santri. |
| `tanggal` | `TEXT` | `NOT NULL` | Tanggal (`YYYY-MM-DD`). |
| `status` | `TEXT` | `NOT NULL` | `HADIR`, `IZIN`, `SAKIT`, atau `ALFA`. |
| `keterangan` | `TEXT` | `NULLABLE` | Catatan alasan izin/sakit. |
| *Constraint Tabel* | — | `UNIQUE(santri_id, tanggal)` | Satu status presensi per santri per hari. |

#### Tabel 5: `setoran_hafalan` (Riwayat Setoran & Draf Mentor)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID transaksi setoran. |
| `sync_uuid` | `TEXT` | `UNIQUE NOT NULL` | UUID transaksi untuk impor `.tpqdraft` idempoten. |
| `santri_id` | `INTEGER` | `NOT NULL REFERENCES santri(id)` | ID santri. |
| `ustadz_id` | `INTEGER` | `NULLABLE REFERENCES ustadz(id)` | ID ustadz penyimak/verifikator. |
| `tanggal_waktu` | `TEXT` | `NOT NULL` | Timestamp ISO-8601 setoran. |
| `metode_bacaan` | `TEXT` | `NOT NULL` | `IQRO`, `UMMI`, `TILAWATI`, `QIRAATI`, `YANBUA`, `TADARUS_ALQURAN`, `TAHFIDZ_BARU`, `MURAJAAH`, `DOA_HARIAN`, `HADITS`, `PRAKTIK_IBADAH`. |
| `nomor_surat` | `INTEGER` | `NULLABLE` | Nomor surat `1–114` (terisi untuk setoran Al-Qur'an). |
| `surat_atau_jilid` | `TEXT` | `NOT NULL` | Nama surat baku, jilid/juz, atau judul doa/materi ibadah. |
| `ayat_mulai` | `INTEGER` | `NULLABLE` | Nomor ayat awal (untuk auto-prefill lanjutan). |
| `ayat_selesai` | `INTEGER` | `NULLABLE` | Nomor ayat akhir (untuk auto-prefill `ayat_selesai + 1`). |
| `ayat_atau_halaman` | `TEXT` | `NOT NULL` | Label ringkas tampilan (contoh: `ayat 1–10`, `hal. 12`, `tuntas`). |
| `is_lulus_tasmi` | `INTEGER` | `NOT NULL DEFAULT 0` | Penanda eksplisit (`1` = Lulus Tasmi' penuh surat ini, memicu `LULUS_TASMI`). |
| `nilai_kelancaran` | `TEXT` | `NOT NULL` | `LANCAR`, `CUKUP`, atau `ULANG`. |
| `nilai_tajwid` | `TEXT` | `NOT NULL` | `A`, `A-`, `B+`, `B`, `C`. |
| `catatan_ustadz` | `TEXT` | `NULLABLE` | Pesan khusus untuk orang tua. |
| `audio_path` | `TEXT` | `NULLABLE` | Path lokal `.m4a` (di-set `NULL` saat dibersihkan otomatis). |
| `status_verifikasi` | `TEXT` | `NOT NULL DEFAULT 'VERIFIED'` | `DRAFT`, `VERIFIED`, atau `REJECTED`. |
| `pencatat_nama` | `TEXT` | `NOT NULL` | Nama ustadz atau Santri Senior penginput. |
| `wa_terkirim` | `INTEGER` | `NOT NULL DEFAULT 0` | Status pengiriman ke WA orang tua (`1`/`0`). |

#### Tabel 6: `progres_surat` (Peta Hafalan & Spaced Repetition — *Lazy Insert* & Recomputable)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID baris progres. |
| `santri_id` | `INTEGER` | `NOT NULL REFERENCES santri(id)` | ID santri. |
| `nomor_surat` | `INTEGER` | `NOT NULL` | Nomor surat `1–114` (`78–114` untuk Juz 30). |
| `nama_surat` | `TEXT` | `NOT NULL` | Nama surat baku dari lookup (bersama metadata `jumlah_ayat`). |
| `status_hafalan` | `TEXT` | `NOT NULL DEFAULT 'BELUM'` | `BELUM`, `PROSES`, `LULUS_TASMI`. |
| `tanggal_lulus` | `TEXT` | `NULLABLE` | Tanggal lulus penuh (`YYYY-MM-DD`). |
| `terakhir_disetor` | `TEXT` | `NULLABLE` | Tanggal setoran/murajaah terakhir (`YYYY-MM-DD`). |
| `interval_hari` | `INTEGER` | `NOT NULL DEFAULT 3` | Interval pengulangan (`3`, `7`, `14`, `30`). |
| `jumlah_lulus_murajaah` | `INTEGER` | `NOT NULL DEFAULT 0` | Jumlah lulus murajaah beruntun. |
| `jadwal_murajaah_berikutnya` | `TEXT` | `NULLABLE` | Tanggal pengingat *Spaced Repetition* (`YYYY-MM-DD`). |
| *Constraint Tabel* | — | `UNIQUE(santri_id, nomor_surat)` | Mencegah duplikasi surat per santri. |

#### Tabel 7: `tagihan_infaq` (Manajemen Infaq Bulanan & Grup Wali)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID tagihan. |
| `santri_id` | `INTEGER` | `NOT NULL REFERENCES santri(id)` | ID santri tertagih. |
| `periode_bulan` | `TEXT` | `NOT NULL` | Format `YYYY-MM`. |
| `nominal_pokok` | `INTEGER` | `NOT NULL` | Nominal dasar bulan berjalan. |
| `nominal_qris_unik` | `INTEGER` | `NOT NULL` | Total nominal + `kode_unik_infaq`. |
| `grup_bayar_kode` | `INTEGER` | `NULLABLE` | Kode unik perwakilan untuk pembayaran gabungan kakak-beradik (1 nomor WA wali). |
| `status_pembayaran` | `TEXT` | `NOT NULL DEFAULT 'BELUM_DIKIRIM'` | `BELUM_DIKIRIM`, `TERKIRIM`, atau `LUNAS`. |
| `metode_bayar` | `TEXT` | `NULLABLE` | `QRIS_UNIK`, `QRIS_STATIS`, `TRANSFER`, `TUNAI`. |
| `tanggal_lunas` | `TEXT` | `NULLABLE` | Timestamp verifikasi lunas (ISO-8601). |
| `catatan_pembayaran` | `TEXT` | `NULLABLE` | Catatan mutasi / selisih MDR. |
| *Constraint Tabel* | — | `UNIQUE(santri_id, periode_bulan)` | Satu tagihan per santri per bulan. |

#### Tabel 8: `jadwal_kelas` (Template Master Jadwal Mingguan)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID template jadwal. |
| `hari_ke` | `INTEGER` | `NOT NULL` | Hari ISO (`1` = Senin s/d `7` = Minggu). |
| `jam_mulai` | `TEXT` | `NOT NULL` | Jam mulai (`HH:mm`). |
| `jam_selesai` | `TEXT` | `NOT NULL` | Jam selesai (`HH:mm`). |
| `nama_kelas` | `TEXT` | `NOT NULL` | Nama sesi/materi (`Iqro`, `Tahfidz`, `Doa Harian`). |
| `ruangan` | `TEXT` | `NOT NULL` | Lokasi belajar (`Teras`, `Ruang tamu`, `Musholla`). |
| `ustadz_utama_id` | `INTEGER` | `NOT NULL REFERENCES ustadz(id)` | ID ustadz tetap. |
| `is_active` | `INTEGER` | `NOT NULL DEFAULT 1` | Status aktif (`1`/`0`). |

#### Tabel 9: `sesi_kelas` (Catatan Aktual, Hari Libur & Pengganti Per Tanggal)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID sesi. |
| `jadwal_id` | `INTEGER` | `NOT NULL REFERENCES jadwal_kelas(id)` | Referensi slot master. |
| `tanggal` | `TEXT` | `NOT NULL` | Tanggal (`YYYY-MM-DD`). |
| `status_kehadiran_ustadz` | `TEXT` | `NOT NULL DEFAULT 'HADIR'` | `HADIR`, `IZIN`, atau `LIBUR`. |
| `ustadz_pengganti_id` | `INTEGER` | `NULLABLE REFERENCES ustadz(id)` | ID ustadz pengganti jika `IZIN`. |
| `catatan` | `TEXT` | `NULLABLE` | Catatan kelas atau keterangan hari libur. |
| *Constraint Tabel* | — | `UNIQUE(jadwal_id, tanggal)` | Satu catatan sesi per jadwal per tanggal. |

#### Tabel 10: `kas_tpq` (Buku Kas Sederhana TPQ)
| Nama Kolom | Tipe Data | Constraint | Deskripsi |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | ID transaksi kas. |
| `tanggal` | `TEXT` | `NOT NULL` | Tanggal transaksi (`YYYY-MM-DD`). |
| `jenis` | `TEXT` | `NOT NULL` | `MASUK` atau `KELUAR`. |
| `kategori` | `TEXT` | `NOT NULL` | Kategori (`Infaq Bulanan`, `Donasi/Kotak Amal`, `Perlengkapan`, `Mukafaah Ustadz`). |
| `nominal` | `INTEGER` | `NOT NULL` | Jumlah uang dalam Rupiah (`> 0`). |
| `keterangan` | `TEXT` | `NULLABLE` | Rincian transaksi. |
| `tagihan_infaq_id` | `INTEGER` | `NULLABLE REFERENCES tagihan_infaq(id) ON DELETE CASCADE` | Terisi otomatis saat `LUNAS`; ikut terhapus otomatis jika status `LUNAS` dibatalkan. |
| `created_at` | `TEXT` | `NOT NULL` | Timestamp ISO-8601 pencatatan. |

#### Indeks Kinerja & Versioning Skema SQLite
* `CREATE INDEX idx_santri_uuid ON santri(uuid);`
* `CREATE INDEX idx_santri_wa ON santri(no_wa_wali);`
* `CREATE INDEX idx_ustadz_uuid ON ustadz(uuid);`
* `CREATE INDEX idx_setoran_santri_tgl ON setoran_hafalan(santri_id, tanggal_waktu);`
* `CREATE INDEX idx_setoran_verifikasi ON setoran_hafalan(status_verifikasi);`
* `CREATE INDEX idx_presensi_tgl ON presensi_santri(tanggal);`
* `CREATE INDEX idx_tagihan_periode ON tagihan_infaq(periode_bulan, status_pembayaran);`
* `CREATE INDEX idx_progres_murajaah ON progres_surat(jadwal_murajaah_berikutnya, status_hafalan);`
* `CREATE INDEX idx_kas_tgl ON kas_tpq(tanggal, jenis);`
* **Migrasi & Kompatibilitas Backup:** Perubahan skema dikelola melalui `DatabaseHelper.schemaVersion` dan callback `onUpgrade` pada `sqflite`. Berkas `.tpqbak`, `.tpqroster`, dan `.tpqdraft` menyertakan field `schema_version` agar proses impor dapat memeriksa versi skema.

---

## 6. Arsitektur Teknis "Zero-Server Cost", Ergonomi UI, Keamanan & Play Store

1. **Stack, Ukuran Bundel (`< 20 MB`) & Visibilitas Android 11+:**
   * **Stack implementasi:** Flutter (Dart) dengan SQLite melalui paket `sqflite`. Implementasi saat ini tidak menggunakan Drift/Room atau Android Native Kotlin + Jetpack Compose.
   * **Audio dan dokumen:** Perekaman audio menggunakan paket Flutter `record` (`AudioRecorder`) dengan AAC-LC, `.m4a`, 32 kbps, mono, dan sample rate 22.050 Hz. Rapor dan piagam PDF dibuat dengan paket `pdf`. Status implementasi Kartu PNG/Canvas native dan Android `PdfDocument` dicatat di [ARSITEKTUR.md](ARSITEKTUR.md). FR-03 tetap menyebut `MediaRecorder` sebagai rumusan kebutuhan fungsional; bagian kebutuhan tersebut tidak diubah.
   * Target ukuran `.aab` `< 20 MB`, *R8/ProGuard shrinking*, *split-per-ABI*, dan pembatasan font merupakan target rancangan; ukuran dan konfigurasi rilis perlu dikonfirmasi dari konfigurasi/build Android.
   * **Manifest `<queries>`:** Mendeklarasikan visibilitas paket `com.whatsapp` dan `com.whatsapp.w4b` (WhatsApp Business) di `AndroidManifest.xml` agar Intent di Android 11+ berjalan andal.

2. **Ergonomi UI/UX Lapangan & Aksesibilitas:**
   * **Desain Satu Tangan (*One-Handed Thumb Zone*):** Tombol aksi primer (`Simpan & Kirim WA`, pilih kelancaran, `+5 ayat`, *Edit Terakhir*) ditempatkan di sepertiga bawah layar.
   * **Target Sentuh & Keterbacaan:** Area sentuh minimal `48×48dp` pada seluruh tombol nilai/absen, kontras WCAG AA untuk pemakaian di teras sore, *safe-area* (`WindowInsets`) terjaga, dan teks Arab/Latin *RTL-safe*.

3. **Keamanan Data, Privasi & Kepatuhan Google Play Console:**
   * **Backup Terenkripsi `.tpqbak` & Recovery Key:** Berkas ekspor lokal dienkripsi **AES-256-GCM** (passphrase/PIN melalui **PBKDF2-HMAC-SHA256, 100.000 iterasi**), tanpa cache `.m4a` secara default (< 1 MB). Saat enkripsi diaktifkan, aplikasi menampilkan **Recovery Key Kertas** sekali tampil untuk dicatat di buku fisik TPQ beserta peringatan bahwa sandi tidak dapat di-reset tanpa kunci pemulihan.
   * ***App Lock* Menu Sensitif:** Tab Infaq/Kas dan Pengaturan/Backup dapat dikunci dengan PIN atau biometrik perangkat.
   * **Izin Minimalis & SHA-1 Play App Signing:** Hanya memakai *User-Initiated Intent* (`wa.me`, `ACTION_SEND` + `FileProvider`). **Bebas** `NotificationListenerService`, `AccessibilityService`, dan SMS. Untuk fitur opsional *Google Drive AppData*, SHA-1 ***App Signing Key* Google Play Console** wajib didaftarkan di Google Cloud OAuth Client ID agar login berfungsi pada APK produksi Play Store.
   * **Privacy Policy & Borang Data Safety:** Halaman *Privacy Policy* statis gratis (GitHub Pages / Cloudflare Pages) selaras dengan pengisian *Data Safety* Play Console.

4. **Strategi Cadangan Data Multi-Lapis (Rp0):**
   * **Lapis 1 (Offline Universal):** Implementasi menyediakan ekspor/pemulihan `.tpqbak` terenkripsi melalui layanan backup lokal.
   * **Lapis 2 (Otomatis Opsional):** *Google Drive AppData Folder API* milik akun Google pengurus TPQ.

---

## 7. Metrik Keberhasilan Produk & Tahapan Rilis (10–12 Minggu)

### 7.1 Metrik Keberhasilan Produk (*Product Success Metrics*)
* **Ukuran `.aab` rilis:** `< 20 MB`.
* **Kecepatan input setoran (dengan *auto-prefill*):** Median `< 10 detik` per santri.
* **Performa perangkat *entry-level*:** *Cold start* `< 2 detik` pada perangkat RAM 2–3 GB.
* **Stabilitas:** *Crash-free sessions* `≥ 99.5%`.

### 7.2 Tahapan Pengembangan & Rilis Play Store

| Fase | Estimasi Waktu | Cakupan Deliverable |
| :--- | :--- | :--- |
| **Fase 1 (MVP Core & Onboarding Cepat)** | Minggu 1–3 | Skema SQLite 10 tabel + migrasi + lookup 114 surat (`jumlah_ayat`) & kurikulum lengkap (termasuk `TADARUS_ALQURAN`, Doa Harian, Ibadah), *Quick Setup Wizard* + Import CSV/Kontak HP + normalisasi `628...`, Form Setoran *auto-prefill* + *Undo*/rekomputasi + `is_lulus_tasmi`, Batch/Auto-Presensi, Template WA + `wa.me` (`<queries>` WA & WAB), Jadwal + `sesi_kelas` + Hari Libur Global, Infaq (lintas bulan/bayar di muka) + `kas_tpq` sinkron + `LUNAS` 1-ketuk, Dashboard 4 KPI, dan `.tpqbak` terenkripsi AES-256 + Recovery Key. |
| **Fase 2 (Rapor Offline & Multi-Perangkat UUID)** | Minggu 4–5 | Generator Kartu PNG & Rapor PDF lengkap (dengan `ttd_image_path` kepala TPQ & 1 font Arab subset ringan), Peta Visual 37 Surat Juz 30 & 114 Surat, *Cloud Backup* Google Drive AppData, Tagihan Gabungan keluarga (`grup_bayar_kode`), *App Lock* menu keuangan, serta ekspor/impor `.tpqroster` & `.tpqdraft` (termasuk draf santri baru sementara). |
| **Fase 3 (Fitur Lanjutan *Overkill-Safe*)** | Minggu 6–7 | Perekam suara `.m4a` native + pembersihan cache audio otomatis (`30 hari`), Algoritma *Spaced Repetition Murajaah*, Generator Sertifikat PDF, *Smart Paste* Mutasi Bank + Konverter QRIS Dinamis (wajib *Uji Pindai Rp1.000* & fallback statis), serta template *Make a Copy* Rapor Web Google Apps Script (Sheet privat, fragment `#token=...`, HTTP 302 + `localStorage` cache, & cabut token). |
| **Fase 4 (Uji Lapangan & Play Store Launch)** | Minggu 8–12 | Uji operasional di TPQ percontohan (uji QRIS lintas bank/e-wallet), pendaftaran SHA-1 *Play App Signing* di Google Cloud, pembuatan halaman *Privacy Policy* gratis & *Data Safety* Play Console, *Closed Testing* wajib (12 tester aktif × 14 hari penuh setelah review awal), optimasi ASO, dan rilis publik v1.0. |

---

## 8. Ringkasan Penyempurnaan Arsitektur (v1.0 → v2.2)

**Catatan teknologi implementasi:** aplikasi saat ini menggunakan Flutter/Dart dan SQLite melalui `sqflite`, bukan Drift. Peta modul dan lapisan kode tersedia di [ARSITEKTUR.md](ARSITEKTUR.md).

1. **Integritas State & Koreksi Kesalahan (v2.2):** Rekomputasi deterministik `progres_surat`/profil saat setoran diedit/dihapus, penghapusan otomatis `kas_tpq` saat `LUNAS` dibatalkan, lookup `jumlah_ayat` + toggle `is_lulus_tasmi`, serta pemisahan `TADARUS_ALQURAN` dari `TAHFIDZ_BARU`.
2. **Alur Infaq & Operasional Nyata TPQ (v2.2):** Dukungan tagihan gabungan keluarga (`grup_bayar_kode`), tunggakan lintas bulan, bayar di muka, santri baru tengah bulan, normalisasi nomor WA `628...`, tombol *Hari Libur TPQ Global*, serta `ttd_image_path` untuk sertifikat PDF.
3. **Sinkronisasi Offline & Keamanan Produksi (v2.1–v2.2):** `uuid` global pada `santri`/`ustadz`, `.tpqroster` + `.tpqdraft` (termasuk draf santri baru sementara), enkripsi AES-256-GCM + *Recovery Key* kertas, *App Lock* keuangan, pendaftaran SHA-1 *Play App Signing*, dan template *Make a Copy* Rapor Web Apps Script ber-fragment `#token=...` + cache `localStorage`.
4. **Kepatuhan Play Store & Kecepatan `< 10 Detik` (v2.0–v2.2):** Bebas `NotificationListenerService`, `<queries>` WA/WAB Android 11+, *auto-prefill* setoran + *Batch Attendance*, retensi audio `.m4a`, serta ergonomi satu tangan (`≥ 48×48dp`).
