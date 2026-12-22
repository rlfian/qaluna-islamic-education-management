# Kebijakan Privasi: QALUNA - Manajemen TPQ

**Berlaku sejak:** 10 Desember 2026 (diperbarui 23 Desember 2026)  
**Pengembang di Google Play:** LABKOMIF UIN Bandung (tim QALUNA / Kelompok 6)  
**Package ID:** `app.project.kelompok6`  
**Kontak privasi:** rlfiann26@gmail.com

Kebijakan ini berlaku untuk aplikasi Android **QALUNA - Manajemen TPQ**. Aplikasi ini ditujukan bagi pengurus TPQ, guru, dan orang tua/wali berusia 18 tahun ke atas.

## 1. Data yang diproses

Mulai versi 1.0.3, pengguna baru perlu masuk dengan akun Google atau email. Data TPQ tersimpan di ruang penyimpanan privat aplikasi pada perangkat Anda dan disinkronkan ke server cloud. TPQ yang sudah dibuat tanpa akun di versi sebelumnya tetap tersimpan di perangkat dan tidak dikirim selama Anda tidak masuk akun.

Data berikut dikirim ke server cloud **setelah Anda masuk** dengan akun Google atau email:

| Data | Contoh | Untuk apa |
|---|---|---|
| Akun | Alamat email, ID pengguna, nama | Masuk dan mengatur hak akses |
| Lembaga dan pengajar | Nama TPQ, alamat TPQ, Kode Lembaga, nama Kepala dan Ustadz, nomor WhatsApp Ustadz | Mengelola lembaga dan mencocokkan akun pengajar |
| Santri dan wali | Nama santri, nama wali, nomor WhatsApp wali, level bacaan, nilai, dan catatan rapor | Rapor, laporan, dan akses wali |
| Setoran hafalan | Surat, ayat, nilai, dan catatan | Memantau perkembangan santri |
| Keuangan lembaga | Tagihan infaq dan buku kas (nominal, tanggal, keterangan) | Administrasi infaq |
| Gambar | Gambar QRIS lembaga dan tanda tangan Kepala | Pembayaran infaq, rapor, dan piagam |

Data berikut **hanya tersimpan di perangkat** dan tidak dikirim ke server kami: presensi, jadwal, PIN, dan rekaman suara.

QALUNA tidak memproses pembayaran, tidak menyimpan data kartu atau rekening bank, tidak mengambil lokasi, dan tidak memakai ID iklan.

## 2. Izin perangkat

- **Mikrofon (`RECORD_AUDIO`):** dipakai hanya saat Ustadz menekan *Rekam* saat menyimak. Rekaman disimpan di perangkat dan hanya keluar dari perangkat jika Anda menekan *Bagikan*.
- **Biometrik (`USE_BIOMETRIC`):** dipakai untuk membuka kunci aplikasi. Verifikasi dilakukan oleh Android; QALUNA tidak menerima data sidik jari atau wajah.
- **Internet (`INTERNET`):** dipakai untuk masuk akun dan sinkronisasi cloud.
- **Kontak:** QALUNA tidak meminta izin kontak. Tombol *Kontak* membuka pemilih kontak Android, dan aplikasi hanya menerima satu nama dan nomor yang Anda pilih.

## 3. Pihak yang menerima data

QALUNA **tidak menjual** data dan tidak menampilkan iklan. Data hanya diproses oleh:

- **Supabase**, penyedia basis data, akun, dan penyimpanan cloud kami.
- **Google**, jika Anda memilih masuk dengan akun Google.
- **Anggota TPQ yang sama**, sesuai perannya. Wali hanya dapat melihat data anaknya sendiri.

Jika Anda menekan tombol kirim WhatsApp atau *Bagikan*, isi pesan atau berkas diserahkan ke aplikasi yang Anda pilih dan mengikuti kebijakan privasi aplikasi tersebut.

## 4. Data anak

QALUNA tidak ditujukan untuk dipakai langsung oleh anak. Data santri dimasukkan oleh pengurus TPQ atau guru. Lembaga bertanggung jawab memperoleh persetujuan orang tua/wali sebelum memasukkan data santri. Orang tua/wali dapat meminta data anaknya diperbaiki atau dihapus melalui TPQ atau kontak privasi di atas.

## 5. Keamanan

- Data dikirim melalui koneksi terenkripsi (HTTPS).
- Akses data cloud dibatasi per lembaga dan per peran dengan *Row-Level Security*.
- Berkas cadangan `.tpqbak` dienkripsi dengan AES-256-GCM memakai sandi Anda.

## 6. Penyimpanan dan penghapusan

- Data cloud disimpan selama akun atau lembaga masih aktif, dan dihapus paling lambat **30 hari** setelah permintaan penghapusan dikonfirmasi.
- Rekaman suara untuk setoran yang laporannya sudah dikirim dihapus otomatis dari perangkat setelah **30 hari**.
- Data di perangkat dapat dihapus lewat *Setelan Android > Aplikasi > QALUNA > Penyimpanan > Hapus data*.

Untuk menghapus akun dan data cloud, buka **Akun dan privasi** (tekan foto atau inisial akun di kanan atas; untuk Kepala ada di tab **Lainnya**), lalu **Hapus akun dan data**, atau ikuti halaman [Penghapusan Akun & Data](DELETE_ACCOUNT.md).

## 7. Perubahan kebijakan

Perubahan diumumkan di halaman ini dengan memperbarui tanggal di bagian atas. Untuk pertanyaan atau permintaan terkait data, hubungi **rlfiann26@gmail.com**.
