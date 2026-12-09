# TPQ Digital — Dokumen PRD & Aset Desain UI/UX

Seluruh aset perancangan produk dan desain antarmuka tersimpan di folder proyek ini untuk siap dilanjutkan ke tahap implementasi Flutter + SQLite (*Offline-First*, Zero-Server Cost).

## Struktur Aset

- **PRD & Spesifikasi Sistem**
  - [`docs/prd_perancangan_tpq_digital.md`](docs/prd_perancangan_tpq_digital.md) — Blueprint v2.2 (`FR-01` s/d `FR-15`, 10 tabel SQLite, keamanan Play Store, & tahapan rilis).
- **Desain FigCraft & Token Flutter**
  - [`design/tpq_digital_ui.figcraft`](design/tpq_digital_ui.figcraft) — Dokumen FigCraft 8 halaman (`29` layar, `20` Component Set, `12` overlay, `6` alur prototipe, `139` tautan navigasi, `23` tautan overlay, `24` tombol kembali).
  - [`design/tpq_tokens.dart`](design/tpq_tokens.dart) — Ekspor token Dart (`TPQTokens`: `24 Color` + `5 double` radius) bertema Hijau Zamrud & Emas Hangat (`WCAG AA/AAA`, font `Nunito Sans` + `Noto Sans Arabic`).
  - [`design/scripts/build_tpq_integrated.mjs`](design/scripts/build_tpq_integrated.mjs) — Skrip pembangun ulang seluruh dokumen FigCraft, token, PNG, dan tautan prototipe.
  - [`design/scripts/dump_inspect.mjs`](design/scripts/dump_inspect.mjs) & [`design/scripts/run_audit_all.py`](design/scripts/run_audit_all.py) — Utilitas ekspor JSON inspeksi dan audit UI/UX Pro Max (`0` temuan `high`/`medium` pada 8 halaman / `2.040` layer).
- **Pratinjau PNG (8 Halaman)**
  - `design/page0_komponen_token.png` — Komponen, varian, token, & 12 overlay
  - `design/role1_kepala_admin.png` — Peran 1: Kepala / Admin / Bendahara (`A1–A5`)
  - `design/role2_ustadz.png` — Peran 2: Ustadz / Ustadzah Penyimak (`U1–U5`)
  - `design/role3_wali_santri.png` — Peran 3: Wali Santri / Orang Tua (`W1–W4`)
  - `design/role4_santri_senior.png` — Peran 4: Santri Senior / Mentor Sebaya (`S1–S3`)
  - `design/role5_alur_semua_peran.png` — Peta alur terintegrasi antar peran
  - `design/page6_onboarding_detail_kepala.png` — Setup & form detail kepala (`D1–D6`)
  - `design/page7_sublayar_kondisi.png` — Pemilih surat, koreksi, pintu wali, piagam, kosong & error (`D7–D12`)

## Catatan Saat Melanjutkan Ke Kode Flutter
1. Tambahkan konstanta jarak (`4/8/12/16/24`), minimum sentuh (`48.0`), dan skala teks bersama `TPQTokens`.
2. Bungkus teks baris padat (`A3`, `W3`) dengan `Flexible`/`Wrap` serta dukung `TextScaler`, `Semantics`, `TextInputType` numerik/telepon, pembersihan berkas suara `.m4a` (>30 hari), dan daftar bertombol `ValueKey`.
