# Panduan Upload QALUNA ke Google Play Console

## 1. File Build & Aset Siap Upload
- **Android App Bundle (`.aab`):** `build/app/outputs/bundle/release/app-release.aab` (ditandatangani dengan `qaluna-release.jks`)
- **Ikon Aplikasi (`512x512` PNG):** `assets/playstore/icon_512x512.png`
- **Feature Graphic (`1024x500` PNG):** `assets/playstore/feature_graphic_1024x500.png`
- **Screenshot Ponsel (5 buah, `1080x2340`):** folder `assets/playstore/screenshots/`

## 2. Teks Listing Play Store (Bahasa Indonesia)
- **Nama Aplikasi (maks. 30 karakter):**
  `QALUNA - Manajemen TPQ`
- **Deskripsi Singkat (maks. 80 karakter):**
  `Kelola santri, setoran tahfidz per ayat, infaq QRIS & rapor wali dalam satu app.`
- **Deskripsi Lengkap:**
  QALUNA membantu lembaga TPQ, TPA, dan rumah tahfidz mengelola kegiatan belajar mengajar harian secara rapi dari satu aplikasi.

  Fitur Utama:
  • Gerbang Peran Terpisah & Sesi Tersimpan: Portal khusus untuk Kepala/Bendahara TPQ, Ustadz/Ustadzah Penyimak, Wali Santri, dan Santri Senior (Mentor Sebaya).
  • Catat Mengaji & Hafalan Per Ayat: Pencatatan setoran Iqro/Tahfidz cepat dengan auto-prefill, rekam audio tasmi', dan pengiriman laporan langsung ke WhatsApp wali.
  • Peta Progres Juz 30 & 114 Surat: Wali santri dapat memantau capaian hafalan anak secara detail per ayat (misal 5/40 ayat) serta mengunduh rapor dan piagam PDF.
  • Tagihan Infaq & QRIS Statis: Buat tagihan bulanan otomatis dengan kode unik, unggah gambar QRIS statis lembaga, catat pelunasan ke buku kas TPQ, dan kirim pengingat WhatsApp.
  • Offline-First + Cloud Supabase: Tetap berjalan tanpa internet dan mendukung sinkronisasi cloud multi-perangkat serta cadangan terenkripsi AES-256 (.tpqbak).

- **Kategori:** Pendidikan (`Education`)
- **URL Kebijakan Privasi:**
  `https://github.com/rlfian/qaluna-islamic-education-management/blob/main/docs/PRIVACY_POLICY.md`

## 3. Jawaban Keamanan Data & Akses Aplikasi (Play Console)
- **Akses Aplikasi:** Semua fungsi utama dapat diakses tanpa akun berbayar; penguji dapat mendaftarkan TPQ baru langsung melalui tombol *Daftarkan TPQ Baru* di layar awal.
- **Izin yang Dipakai:**
  - `INTERNET`: Sinkronisasi cloud Supabase.
  - `READ_CONTACTS`: Mengisi nomor WhatsApp wali santri saat tombol *Kontak* ditekan.
  - `RECORD_AUDIO`: Merekam audio tasmi' santri oleh Ustadz.
  - `USE_BIOMETRIC`: Kunci keamanan buku kas lokal.
- **Iklan:** Tidak berisi iklan (`No`).
- **Target Audiens:** Guru, pengelola TPQ, dan orang tua/wali santri (18+ / Pendidik & Orang Tua).
