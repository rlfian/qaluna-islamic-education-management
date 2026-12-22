# Panduan QALUNA untuk iPhone

Versi iOS masih tahap uji coba dan berada di branch `ios-support`. Versi yang sudah terbit adalah [versi Android](https://play.google.com/store/apps/details?id=app.project.kelompok6).

## Status

| Bagian | Status |
|---|---|
| Build untuk iPhone | Berhasil di GitHub Actions |
| Mode offline di simulator: keempat peran, database, PIN, cadangan, rapor PDF | Lulus uji otomatis |
| Pemilih kontak | Merespons di simulator |
| Rekam suara, Face ID, WhatsApp, berbagi berkas | Belum diuji di iPhone sungguhan |
| Login email, login Google, dan sinkronisasi cloud | Belum diuji di iOS |

**Kebutuhan:** iPhone dengan iOS 15 atau lebih baru. Bundle ID aplikasi: `app.project.kelompok6`.

## 1. Mengambil hasil build dari GitHub

Setiap push ke `ios-support` menjalankan workflow [`ios.yml`](../.github/workflows/ios.yml).

1. Masuk ke GitHub, lalu buka tab **Actions** dan pilih workflow **iOS**.
2. Buka proses terbaru yang bertanda centang hijau.
3. Di bagian **Artifacts**, unduh `qaluna-ios-unsigned`.
4. Ekstrak ZIP tersebut. Isinya `qaluna-ios-unsigned.ipa`.

Artefak terhapus otomatis setelah 14 hari. Build ini **hanya mode offline** karena tidak memuat konfigurasi Supabase.

## 2. Memasang di iPhone dari Windows

Berkas IPA belum ditandatangani, jadi harus ditandatangani dengan akun Apple. Salah satu alatnya adalah [Sideloadly](https://sideloadly.io/), yaitu aplikasi pihak ketiga yang bukan buatan Apple maupun tim QALUNA.

1. Pasang Sideloadly dan ikuti kebutuhan iTunes/iCloud yang disebut di situsnya.
2. Sambungkan iPhone lewat USB, lalu ketuk **Trust / Percayai** di iPhone.
3. Buka Sideloadly, pilih `qaluna-ios-unsigned.ipa`, masukkan akun Apple, lalu mulai pemasangan.
4. Di iPhone, buka **Settings > General > VPN & Device Management**, lalu percayai akun pengembang Anda.
5. Pada iOS 16 atau lebih baru, aktifkan **Settings > Privacy & Security > Developer Mode**, lalu mulai ulang iPhone.

> [!TIP]
> Alat ini meminta kata sandi akun Apple. Sebaiknya gunakan akun Apple khusus uji coba, bukan akun utama.

Dengan akun Apple gratis, aplikasi berhenti berfungsi setelah **7 hari** dan perlu dipasang ulang. Buat cadangan `.tpqbak` sebelum memasang ulang. Menghapus aplikasi dari iPhone juga menghapus datanya.

## 3. Membangun di Mac

Butuh macOS, Xcode, dan Flutter 3.50.1 (versi yang dipakai di workflow).

```bash
git clone -b ios-support https://github.com/rlfian/qaluna-islamic-education-management.git
cd qaluna-islamic-education-management
flutter pub get
open ios/Runner.xcworkspace
```

Di Xcode, pilih **Runner > Signing & Capabilities**, lalu pilih **Team** Anda. Jika Bundle ID sudah dipakai akun lain, ganti dengan ID milik Anda. Setelah itu jalankan:

```bash
flutter run                                      # mode offline
flutter run --dart-define-from-file=.env         # dengan cloud
```

Isi `.env` dijelaskan di [README](../README.md#menjalankan-dari-kode-sumber). Login email cukup memakai `SUPABASE_URL` dan `SUPABASE_ANON_KEY`.

## 4. Mengaktifkan login Google

Tanpa langkah ini, tombol Google hanya menampilkan pesan bahwa login Google belum aktif.

1. Di Google Cloud Console, pada proyek yang sama dengan versi Android, buat **OAuth client ID** berjenis **iOS**. Isi Bundle ID sesuai aplikasi yang dipasang.
2. Tambahkan client ID itu ke `.env`. `GOOGLE_WEB_CLIENT_ID` tetap harus terisi.

   ```text
   GOOGLE_IOS_CLIENT_ID=ANGKA-KODE.apps.googleusercontent.com
   ```

3. Salin `ios/Flutter/Google.xcconfig.example` menjadi `ios/Flutter/Google.xcconfig`, lalu isi dengan client ID yang **dibalik**:

   ```text
   GOOGLE_IOS_REVERSED_CLIENT_ID=com.googleusercontent.apps.ANGKA-KODE
   ```

4. Di Supabase, buka **Authentication > Providers > Google**, lalu tambahkan client ID iOS ke daftar **Client IDs**. Jangan hapus client ID yang sudah ada, karena dipakai versi Android.
5. Bangun ulang aplikasi dengan `--dart-define-from-file=.env`.

Jika login gagal dengan pesan tentang **nonce**, Supabase menyediakan opsi **Skip nonce checks** pada penyedia Google. Opsi ini melonggarkan satu pemeriksaan keamanan untuk semua pengguna, termasuk Android, jadi aktifkan hanya jika memang diperlukan dan disetujui tim.

`.env` dan `Google.xcconfig` sudah dikecualikan dari Git. Jangan meng-commit keduanya.

## 5. Menjalankan uji otomatis

```bash
flutter devices
flutter test integration_test/app_smoke_test.dart -d ID_SIMULATOR
```

> [!WARNING]
> Uji ini menulis data contoh dan butuh pemasangan baru. Jalankan di simulator, jangan di HP yang berisi data TPQ asli.

## 6. Daftar uji di iPhone

- [ ] Daftarkan TPQ baru dan buat PIN Kepala
- [ ] Pilih nomor wali dari kontak
- [ ] Rekam tasmi', lalu bagikan rekamannya
- [ ] Simpan setoran dan kirim laporan ke WhatsApp
- [ ] Buka portal Kepala dengan Face ID atau Touch ID
- [ ] Unggah gambar QRIS dan pastikan tampil di portal wali
- [ ] Simpan cadangan `.tpqbak`, lalu pulihkan
- [ ] Bagikan rapor dan piagam PDF
- [ ] Pasang versi lebih baru tanpa menghapus aplikasi, lalu pastikan data dan gambar QRIS tetap ada
- [ ] Dengan build cloud: login email, gabung memakai Kode Lembaga, dan sinkronisasi

## 7. Sebelum terbit di App Store

- **Akun Apple Developer** berbayar, sekitar US$99 per tahun.
- **Pilihan login setara:** App Store umumnya memintanya jika aplikasi memakai login Google, misalnya Sign in with Apple. Fitur ini belum ada.
- **Penghapusan akun:** Apple meminta proses hapus akun dapat dimulai dari dalam aplikasi. QALUNA saat ini mengirim permintaannya lewat email, jadi perlu dicek apakah cukup.
- **Lisensi:** GPL-3.0 dikenal bermasalah dengan ketentuan App Store. Semua pemegang hak cipta di tim perlu menyetujui izin tambahan lebih dulu.
- **Pernyataan privasi dan enkripsi** di App Store Connect, karena cadangan memakai AES-256.
- **Kebijakan privasi** perlu diperbarui, karena saat ini hanya membahas aplikasi Android.
