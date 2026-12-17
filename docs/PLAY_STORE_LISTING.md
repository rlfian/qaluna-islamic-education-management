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

## 3. Isian Konten Aplikasi (Play Console)

| Pernyataan | Isian yang benar |
|---|---|
| Kebijakan privasi | URL di atas |
| Iklan / ID iklan | Tidak |
| Detail login | Ya, ada bagian yang dibatasi; petunjuk "Head of TPQ (offline demo, no account needed)" |
| Audiens target | 18 tahun ke atas |
| Fitur keuangan, kesehatan, aplikasi pemerintah | Tidak ada |
| Pembuatan akun | Nama pengguna dan sandi; OAuth |
| URL hapus akun | `https://github.com/rlfian/qaluna-islamic-education-management/blob/main/docs/DELETE_ACCOUNT.md` |

**Izin:** `INTERNET`, `RECORD_AUDIO`, `USE_BIOMETRIC`. Tidak ada izin kontak, lokasi, atau penyimpanan.

### Keamanan Data
Dikumpulkan, tidak dibagikan, dienkripsi saat dikirim, opsional (hanya jika pengguna masuk akun), tujuan *Fungsi aplikasi* (email dan ID pengguna juga *Pengelolaan akun*):

- Info pribadi: Nama, Alamat email, ID pengguna, Nomor telepon
- Info keuangan: Info keuangan lainnya (infaq dan buku kas)
- Foto dan video: Foto (QRIS dan tanda tangan)
- Aktivitas aplikasi: **Konten lain buatan pengguna** (catatan setoran dan rapor) - *belum dicentang di Console per 17 Des 2026*

Rekaman suara dan presensi tidak dikirim ke server, jadi tidak dinyatakan.

## 4. Catatan Rilis 1.0.2
```
<id>
- Pesan kesalahan kini tampil tepat di kolom yang perlu diperbaiki
- Memilih kontak wali tanpa meminta izin kontak
- Menu Akun & Privasi, termasuk permintaan hapus akun
- Cadangan bisa disimpan langsung ke HP
- PIN Kepala wajib dibuat saat masuk di HP baru
- Tampilan lebih rapi di layar kecil dan perbaikan sinkronisasi cloud
</id>
```

## 5. Sebelum Menekan "Kirim untuk Ditinjau"
- [x] Uji di HP lulus (Samsung A16, Android 16, 17 Des 2026, mode offline dan cloud)
- [x] Perubahan sudah di-push (halaman privasi dibaca dari GitHub)
- [ ] Rilis Produksi berisi 4 (1.0.2), bukan 3 (1.0.1)
- [ ] Keamanan Data ditambah "Konten lain buatan pengguna"
- [ ] Bahasa listing utama sesuai (saat ini en-US dengan teks Indonesia)
- [ ] Status pedagang dinyatakan oleh pemilik akun
