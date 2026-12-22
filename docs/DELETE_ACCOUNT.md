# Penghapusan Akun & Data — QALUNA - Manajemen TPQ

Halaman ini menjelaskan cara meminta penghapusan akun dan data untuk aplikasi **QALUNA - Manajemen TPQ** (package `app.project.kelompok6`), dikembangkan oleh **LABKOMIF UIN Bandung** (tim QALUNA / Kelompok 6).

## Cara meminta penghapusan akun

Dari aplikasi: buka **Akun dan privasi** (tekan foto atau inisial akun di kanan atas; untuk Kepala ada di tab **Lainnya**), lalu pilih **Hapus akun dan data**. Atau langsung lewat email:

1. Kirim email ke **rlfiann26@gmail.com** dengan subjek **"Hapus Akun QALUNA"**.
2. Kirim email itu **dari alamat email yang terdaftar** di akun QALUNA Anda (email login atau akun Google yang dipakai untuk masuk).
3. Sebutkan **Kode Lembaga** TPQ Anda (format `QAL-XXXX`) jika Anda Kepala/Admin lembaga dan ingin seluruh data lembaga ikut dihapus.
4. Kami akan membalas untuk konfirmasi, lalu memproses penghapusan dalam **paling lambat 30 hari** sejak konfirmasi.

## Data yang dihapus

- Akun login (alamat email dan identitas Google Sign-In) di Supabase Auth.
- Keanggotaan Anda di lembaga TPQ.
- Jika yang meminta adalah Kepala/Admin lembaga: seluruh data cloud lembaga tersebut, yaitu profil TPQ, data ustadz, data santri dan wali (nama, nomor WhatsApp), setoran hafalan, tagihan infaq, buku kas, serta gambar QRIS dan tanda tangan di Supabase Storage.

## Data yang disimpan

- Tidak ada data yang kami simpan setelah penghapusan selesai, kecuali cadangan sistem Supabase yang terhapus otomatis dalam **7 hari**.
- Data yang tersimpan **di perangkat Anda** (database lokal, presensi, rekaman suara, dan file cadangan `.tpqbak`) tidak dapat kami hapus dari jauh. Hapus sendiri dengan menghapus data aplikasi di *Setelan Android → Aplikasi → QALUNA → Penyimpanan → Hapus data*, lalu hapus file `.tpqbak` yang pernah Anda ekspor.

## Menghapus sebagian data tanpa menghapus akun

Anda dapat menonaktifkan santri dan membatalkan setoran langsung dari dalam aplikasi. Untuk meminta penghapusan data tertentu dari cloud tanpa menghapus akun, kirim email ke alamat di atas dengan subjek **"Hapus Data QALUNA"** dan sebutkan data yang ingin dihapus.
