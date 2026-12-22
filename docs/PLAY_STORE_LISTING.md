# Panduan Upload QALUNA ke Google Play Console

## 1. File Build & Aset Siap Upload
- **Android App Bundle (`.aab`):** `build/app/outputs/bundle/release/app-release.aab` (ditandatangani dengan `qaluna-release.jks`)
- **Ikon Aplikasi (`512x512` PNG):** `assets/playstore/icon_512x512.png`
- **Feature Graphic (`1024x500` PNG):** `assets/playstore/feature_graphic_1024x500.png`
- **Screenshot Ponsel (8 buah, `1080x2340`):** folder `assets/playstore/screenshots/`

## 2. Teks Listing Play Store (Bahasa Indonesia)
- **Nama Aplikasi (maks. 30 karakter):**
  `QALUNA - Manajemen TPQ`
- **Deskripsi Singkat (maks. 80 karakter):**
  `Kelola santri, setoran tahfidz per ayat, infaq QRIS & rapor wali dalam satu app.`
- **Deskripsi Lengkap:**
  QALUNA membantu lembaga TPQ, TPA, dan rumah tahfidz mengelola kegiatan belajar mengajar harian secara rapi dari satu aplikasi.

  Fitur Utama:
  • Satu aplikasi untuk Kepala TPQ, ustadz, wali santri, dan santri senior. Setiap peran hanya melihat yang diperlukan.
  • Catat setoran Iqro, bacaan Al-Qur'an 30 juz per halaman atau per ayat, dan hafalan semua surat. Rekam suara santri, lalu kabari wali lewat WhatsApp.
  • Wali bisa memantau jilid, bacaan Al-Qur'an, hafalan surat, dan rapor anaknya, serta menyimpan rapor dalam bentuk PDF.
  • Buat tagihan infaq bulanan dengan kode unik, tampilkan QRIS milik TPQ, catat pembayaran, dan kelola buku kas.
  • Masukkan daftar santri langsung dari berkas Excel atau CSV.
  • Tetap bisa dipakai tanpa internet setelah masuk. Data disamakan dengan HP lain saat tersambung, dan bisa dicadangkan dengan kata sandi.

  Untuk mulai memakai QALUNA, masuk dengan akun Google atau email. QALUNA tidak memproses pembayaran; infaq dibayar langsung ke rekening atau QRIS milik TPQ.

- **Kategori:** Pendidikan (`Education`)
- **URL Kebijakan Privasi:**
  `https://github.com/rlfian/qaluna-islamic-education-management/blob/main/docs/PRIVACY_POLICY.md`

## 3. Isian Konten Aplikasi (Play Console)

| Pernyataan | Isian yang benar |
|---|---|
| Kebijakan privasi | URL di atas |
| Iklan / ID iklan | Tidak |
| Detail login | Ya, semua fitur perlu akun; isi email dan sandi akun peninjau serta petunjuk di bagian 3a |
| Audiens target | 18 tahun ke atas |
| Fitur keuangan, kesehatan, aplikasi pemerintah | Tidak ada |
| Pembuatan akun | Nama pengguna dan sandi; OAuth |
| URL hapus akun | `https://github.com/rlfian/qaluna-islamic-education-management/blob/main/docs/DELETE_ACCOUNT.md` |

**Izin:** `INTERNET`, `RECORD_AUDIO`, `USE_BIOMETRIC`. Tidak ada izin kontak, lokasi, atau penyimpanan.

### Keamanan Data
Dikumpulkan, tidak dibagikan, dienkripsi saat dikirim, tujuan *Fungsi aplikasi* (email dan ID pengguna juga *Pengelolaan akun*). Sejak 1.0.3 akun wajib, jadi **Alamat email dan ID pengguna ditandai wajib**; yang lain tetap opsional karena diisi sendiri oleh pengguna:

- Info pribadi: Nama, Alamat email, ID pengguna, Nomor telepon
- Info keuangan: Info keuangan lainnya (infaq dan buku kas)
- Foto dan video: Foto (QRIS dan tanda tangan)
- Aktivitas aplikasi: **Konten lain buatan pengguna** (catatan setoran dan rapor)

Rekaman suara dan presensi tidak dikirim ke server, jadi tidak dinyatakan.

### 3a. Detail login untuk peninjau
Petunjuk lama ("offline demo, no account needed") **harus diganti**, karena versi 1.0.3 wajib akun. Email dan sandi diisi pemilik di Play Console, jangan ditulis di repo ini.

```
All features require an account. Please use the account above.
1. On the first screen tap "Masuk dengan email" (Sign in with email), type the email and password, then tap "Masuk".
2. The demo school opens as Head of TPQ. The app asks you to create a PIN: type any 4 digits twice (for example 1234) and tap "Simpan" (Save).
3. Tabs at the bottom: Beranda (home), Santri (students), Infaq (fees), Kas (cash book), Lainnya (more).
4. If a fingerprint prompt appears, cancel it and type the PIN from step 2.
No verification code, payment or special device is needed.
```

## 4. Catatan Rilis 1.0.3
```
<id>
- Tampilan baru di semua halaman, dengan tema terang dan gelap
- Masuk dengan akun Google atau email, lalu gabung memakai kode TPQ
- Al-Qur'an lengkap 30 juz: catat bacaan per halaman (1-604) atau per surat dan ayat
- Masukkan daftar santri dari berkas Excel
- Tagihan kakak dan adik digabung dalam satu keluarga
- Perbaikan rapor anak dan sinkronisasi data
</id>
```

## 5. Sebelum Menekan "Kirim untuk Ditinjau"
- [x] Uji di HP lulus (Samsung A16, 22-23 Des 2026, versi uji: Google, kode TPQ, Excel, rekam, WhatsApp, cadangan)
- [ ] Kebijakan privasi dan halaman hapus akun sudah di-push ke `main`
- [ ] Detail login berisi akun peninjau dan petunjuk 3a
- [ ] Keamanan Data: email dan ID pengguna menjadi wajib
- [ ] Deskripsi, 8 screenshot, dan catatan rilis baru terpasang
- [ ] Rilis Produksi berisi 5 (1.0.3)
- [ ] Status pedagang dinyatakan oleh pemilik akun (batas Februari 2027)
