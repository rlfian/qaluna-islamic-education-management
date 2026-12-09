-- QALUNA Islamic Education Management System
-- Multi-Tenant PostgreSQL + Row-Level Security (RLS) Migration for Supabase

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Institutions (TPQ)
CREATE TABLE IF NOT EXISTS public.tpq_institutions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  kode_tpq TEXT UNIQUE NOT NULL,
  nama_tpq TEXT NOT NULL,
  nama_kepala_tpq TEXT,
  alamat TEXT,
  metode_bacaan_default TEXT NOT NULL DEFAULT 'IQRO',
  nominal_infaq_default INTEGER NOT NULL DEFAULT 0,
  qris_mode TEXT NOT NULL DEFAULT 'STATIS',
  qris_static_payload TEXT,
  qris_image_url TEXT,
  ttd_image_url TEXT,
  template_wa_setoran TEXT,
  template_wa_infaq TEXT,
  created_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. Memberships (Links Google/Auth Users to TPQ + Role for Auto-Detection & RLS)
CREATE TABLE IF NOT EXISTS public.tpq_memberships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tpq_id UUID NOT NULL REFERENCES public.tpq_institutions(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('kepala', 'ustadz', 'wali', 'mentor')),
  display_name TEXT NOT NULL,
  no_wa TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(tpq_id, email, role)
);

-- 3. Ustadz
CREATE TABLE IF NOT EXISTS public.ustadz (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tpq_id UUID NOT NULL REFERENCES public.tpq_institutions(id) ON DELETE CASCADE,
  nama TEXT NOT NULL,
  email TEXT,
  no_wa TEXT,
  spesialisasi TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. Santri
CREATE TABLE IF NOT EXISTS public.santri (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tpq_id UUID NOT NULL REFERENCES public.tpq_institutions(id) ON DELETE CASCADE,
  nama TEXT NOT NULL,
  nama_wali TEXT NOT NULL,
  email_wali TEXT,
  no_wa_wali TEXT,
  level_bacaan TEXT NOT NULL,
  nilai_tajwid_terakhir TEXT NOT NULL DEFAULT 'B+',
  catatan_rapor TEXT,
  kode_akses_rapor TEXT NOT NULL,
  pin_rapor TEXT,
  status_infaq TEXT NOT NULL DEFAULT 'REGULER',
  nominal_infaq_khusus INTEGER,
  kode_unik_infaq INTEGER,
  is_active BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5. Setoran Hafalan
CREATE TABLE IF NOT EXISTS public.setoran_hafalan (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tpq_id UUID NOT NULL REFERENCES public.tpq_institutions(id) ON DELETE CASCADE,
  santri_id UUID NOT NULL REFERENCES public.santri(id) ON DELETE CASCADE,
  ustadz_id UUID REFERENCES public.ustadz(id),
  tanggal_waktu TIMESTAMPTZ NOT NULL DEFAULT now(),
  metode_bacaan TEXT NOT NULL,
  nomor_surat INTEGER,
  surat_atau_jilid TEXT NOT NULL,
  ayat_mulai INTEGER,
  ayat_selesai INTEGER,
  ayat_atau_halaman TEXT NOT NULL,
  is_lulus_tasmi BOOLEAN NOT NULL DEFAULT false,
  nilai_kelancaran TEXT NOT NULL,
  nilai_tajwid TEXT NOT NULL,
  catatan_ustadz TEXT,
  status_verifikasi TEXT NOT NULL DEFAULT 'VERIFIED',
  pencatat_nama TEXT NOT NULL
);

-- 6. Tagihan Infaq & Kas TPQ
CREATE TABLE IF NOT EXISTS public.tagihan_infaq (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tpq_id UUID NOT NULL REFERENCES public.tpq_institutions(id) ON DELETE CASCADE,
  santri_id UUID NOT NULL REFERENCES public.santri(id) ON DELETE CASCADE,
  periode_bulan TEXT NOT NULL,
  nominal_pokok INTEGER NOT NULL,
  nominal_qris_unik INTEGER NOT NULL,
  grup_bayar_kode INTEGER,
  status_pembayaran TEXT NOT NULL DEFAULT 'BELUM_DIKIRIM',
  metode_bayar TEXT,
  tanggal_lunas TIMESTAMPTZ,
  catatan_pembayaran TEXT,
  UNIQUE(santri_id, periode_bulan)
);

CREATE TABLE IF NOT EXISTS public.kas_tpq (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tpq_id UUID NOT NULL REFERENCES public.tpq_institutions(id) ON DELETE CASCADE,
  tanggal DATE NOT NULL,
  jenis TEXT NOT NULL CHECK (jenis IN ('MASUK', 'KELUAR')),
  kategori TEXT NOT NULL,
  nominal INTEGER NOT NULL CHECK (nominal > 0),
  keterangan TEXT,
  tagihan_infaq_id UUID REFERENCES public.tagihan_infaq(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Enable Row-Level Security on ALL tables
ALTER TABLE public.tpq_institutions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tpq_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ustadz ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.santri ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.setoran_hafalan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tagihan_infaq ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kas_tpq ENABLE ROW LEVEL SECURITY;

-- Helper function: verify authenticated user belongs to tpq_id
CREATE OR REPLACE FUNCTION public.is_tpq_member(target_tpq_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.tpq_memberships m
    WHERE m.tpq_id = target_tpq_id
      AND (m.user_id = auth.uid() OR lower(m.email) = lower(auth.jwt() ->> 'email'))
  );
$$;

-- Policies: strict per-TPQ isolation
CREATE POLICY "Members read own TPQ" ON public.tpq_institutions
  FOR SELECT USING (public.is_tpq_member(id) OR created_by = auth.uid());
CREATE POLICY "Authenticated create TPQ" ON public.tpq_institutions
  FOR INSERT WITH CHECK (auth.uid() = created_by);
CREATE POLICY "Kepala updates own TPQ" ON public.tpq_institutions
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.tpq_memberships m
      WHERE m.tpq_id = id AND m.role = 'kepala'
        AND (m.user_id = auth.uid() OR lower(m.email) = lower(auth.jwt() ->> 'email'))
    )
  );

CREATE POLICY "User reads own memberships" ON public.tpq_memberships
  FOR SELECT USING (user_id = auth.uid() OR lower(email) = lower(auth.jwt() ->> 'email') OR public.is_tpq_member(tpq_id));
CREATE POLICY "Kepala manages memberships" ON public.tpq_memberships
  FOR ALL USING (public.is_tpq_member(tpq_id));

CREATE POLICY "TPQ members access ustadz" ON public.ustadz
  FOR ALL USING (public.is_tpq_member(tpq_id));
CREATE POLICY "TPQ members access santri" ON public.santri
  FOR ALL USING (public.is_tpq_member(tpq_id));
CREATE POLICY "TPQ members access setoran" ON public.setoran_hafalan
  FOR ALL USING (public.is_tpq_member(tpq_id));
CREATE POLICY "TPQ members access tagihan" ON public.tagihan_infaq
  FOR ALL USING (public.is_tpq_member(tpq_id));
CREATE POLICY "TPQ members access kas" ON public.kas_tpq
  FOR ALL USING (public.is_tpq_member(tpq_id));

-- Storage bucket for static QRIS images & TTD PNGs
INSERT INTO storage.buckets (id, name, public)
VALUES ('qaluna-assets', 'qaluna-assets', true)
ON CONFLICT (id) DO NOTHING;
