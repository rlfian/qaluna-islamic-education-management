# Kebijakan Privasi — QALUNA Islamic Education Management System

**Berlaku sejak:** 10 Desember 2026 (diperbarui 11 Desember 2026)  
**Pengembang:** QALUNA / Kelompok 6  
**Package ID:** `app.project.kelompok6`  
**Kontak:** rlfiann26@gmail.com

## 1. Data yang Kami Kumpulkan & Proses
QALUNA dirancang dengan arsitektur **offline-first** (penyimpanan lokal SQLite terenkripsi di perangkat) serta sinkronisasi cloud opsional melalui **Supabase**:
- **Data Lembaga & Pengurus:** Nama TPQ, kode lembaga unik (`QAL-XXXX`), nama Kepala/Ustadz, dan alamat email akun pengelola (jika mengaktifkan sinkronisasi Cloud, login email, atau Google Sign-In).
- **Gambar yang Diunggah:** Gambar QRIS statis lembaga dan tanda tangan (TTD) untuk rapor/piagam, disimpan di Supabase Storage bila sinkronisasi Cloud aktif.
- **Catatan Keuangan Lembaga:** Tagihan infaq dan buku kas TPQ (nominal, tanggal, keterangan). QALUNA tidak memproses pembayaran dan tidak menyimpan data kartu atau rekening bank.
- **Data Santri & Wali:** Nama santri, nama wali, nomor WhatsApp wali, catatan perkembangan mengaji/tahfidz per ayat, presensi, dan status tagihan infaq.
- **Kontak Perangkat (`READ_CONTACTS`):** Hanya diakses ketika pengurus memilih tombol *Ambil dari Kontak* untuk mengisi nama dan nomor WhatsApp wali santri secara cepat. QALUNA tidak mengunggah seluruh daftar kontak Anda ke server.
- **Rekaman Suara (`RECORD_AUDIO`):** Hanya diakses ketika Ustadz menekan tombol *Rekam Tasmi'* untuk mencatat audio bacaan santri secara lokal.
- **Biometrik (`USE_BIOMETRIC`):** Hanya digunakan untuk mengunci akses buku kas/pencadangan di perangkat pengguna; data biometrik tidak pernah meninggalkan perangkat.

## 2. Penggunaan & Keamanan Data
- Data hanya digunakan untuk operasional pendidikan TPQ/Tahfidz (absensi, setoran hafalan, rapor wali, infaq QRIS statis, dan buku kas lembaga).
- Setiap lembaga TPQ terisolasi secara ketat melalui **Kode Lembaga** dan kebijakan *Row-Level Security (RLS)* di Supabase.
- Cadangan data lokal (`.tpqbak`) dienkripsi menggunakan **AES-256-GCM**.
- QALUNA **tidak** menjual, menyewakan, atau membagikan data pengguna ke pihak ketiga maupun jaringan iklan.

## 3. Hak Pengguna & Penghapusan Data
Pengguna dapat mengekspor, mencadangkan, atau menghapus seluruh data lokal kapan saja dari menu **Cadangan** atau dengan menghapus data aplikasi di setelan Android. Untuk menghapus akun dan data cloud Supabase, ikuti langkah di halaman [Penghapusan Akun & Data](DELETE_ACCOUNT.md).
