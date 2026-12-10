-- QALUNA 002: role-aware access, join-by-code for Ustadz/Wali, fixed RLS.
--
-- Fixes:
--   * A newly created TPQ could never get its Kepala membership (the membership
--     policy required being a member already), so cloud sync silently failed.
--   * "Kepala updates own TPQ" compared m.tpq_id = m.id (always false).
--   * Any member could insert memberships (e.g. a wali promoting itself to kepala).
--   * Wali could read every santri, bill and setoran of the TPQ.
-- Adds:
--   * register_tpq(): atomic create/claim of a TPQ + kepala membership.
--   * join_tpq(): Ustadz/Wali join with Kode Lembaga + the WhatsApp number the
--     Kepala registered for them (rate-limited).

-- 1. Membership links to the exact santri (wali) or ustadz row
ALTER TABLE public.tpq_memberships
  ADD COLUMN IF NOT EXISTS santri_id UUID REFERENCES public.santri(id) ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS ustadz_id UUID REFERENCES public.ustadz(id) ON DELETE CASCADE;

ALTER TABLE public.tpq_memberships
  DROP CONSTRAINT IF EXISTS tpq_memberships_tpq_id_email_role_key;

CREATE UNIQUE INDEX IF NOT EXISTS tpq_memberships_unique_link
  ON public.tpq_memberships (
    tpq_id, user_id, role,
    COALESCE(santri_id, '00000000-0000-0000-0000-000000000000'::uuid),
    COALESCE(ustadz_id, '00000000-0000-0000-0000-000000000000'::uuid)
  );

CREATE TABLE IF NOT EXISTS public.tpq_join_attempts (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE public.tpq_join_attempts ENABLE ROW LEVEL SECURITY;

-- 2. Helpers (membership is bound to auth.uid(), never to an unverified email)
CREATE OR REPLACE FUNCTION public.is_tpq_member(target_tpq_id UUID)
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.tpq_memberships m
    WHERE m.tpq_id = target_tpq_id AND m.user_id = auth.uid()
  );
$$;

CREATE OR REPLACE FUNCTION public.tpq_has_role(target_tpq_id UUID, roles TEXT[])
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.tpq_memberships m
    WHERE m.tpq_id = target_tpq_id AND m.user_id = auth.uid() AND m.role = ANY(roles)
  );
$$;

CREATE OR REPLACE FUNCTION public.wali_sees_santri(target_santri_id UUID)
RETURNS BOOLEAN LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.tpq_memberships m
    WHERE m.role = 'wali' AND m.santri_id = target_santri_id AND m.user_id = auth.uid()
  );
$$;

CREATE OR REPLACE FUNCTION public.qaluna_norm_wa(raw TEXT)
RETURNS TEXT LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE v TEXT := regexp_replace(COALESCE(raw, ''), '\D', '', 'g');
BEGIN
  IF v LIKE '0%' THEN v := '62' || substr(v, 2);
  ELSIF v LIKE '8%' THEN v := '62' || v;
  END IF;
  RETURN v;
END;
$$;

-- 3. Drop every old policy, then recreate role-aware ones
DO $$
DECLARE p RECORD;
BEGIN
  FOR p IN
    SELECT tablename, policyname FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN ('tpq_institutions','tpq_memberships','ustadz','santri',
                        'setoran_hafalan','tagihan_infaq','kas_tpq')
  LOOP
    EXECUTE format('DROP POLICY %I ON public.%I', p.policyname, p.tablename);
  END LOOP;
END $$;

-- Institutions
CREATE POLICY inst_select ON public.tpq_institutions FOR SELECT
  USING (public.is_tpq_member(id) OR created_by = auth.uid());
CREATE POLICY inst_insert ON public.tpq_institutions FOR INSERT
  WITH CHECK (created_by = auth.uid());
CREATE POLICY inst_update ON public.tpq_institutions FOR UPDATE
  USING (public.tpq_has_role(id, ARRAY['kepala']));

-- Memberships: everyone reads their own rows; kepala manages the TPQ's rows
CREATE POLICY mem_select ON public.tpq_memberships FOR SELECT
  USING (user_id = auth.uid() OR public.tpq_has_role(tpq_id, ARRAY['kepala']));
CREATE POLICY mem_kepala_write ON public.tpq_memberships FOR ALL
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala']))
  WITH CHECK (public.tpq_has_role(tpq_id, ARRAY['kepala']));
CREATE POLICY mem_self_delete ON public.tpq_memberships FOR DELETE
  USING (user_id = auth.uid());

-- Ustadz
CREATE POLICY ustadz_select ON public.ustadz FOR SELECT
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala','ustadz','mentor']));
CREATE POLICY ustadz_kepala_write ON public.ustadz FOR ALL
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala']))
  WITH CHECK (public.tpq_has_role(tpq_id, ARRAY['kepala']));

-- Santri
CREATE POLICY santri_select ON public.santri FOR SELECT
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala','ustadz','mentor'])
         OR public.wali_sees_santri(id));
CREATE POLICY santri_kepala_write ON public.santri FOR ALL
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala']))
  WITH CHECK (public.tpq_has_role(tpq_id, ARRAY['kepala']));

-- Setoran
CREATE POLICY setoran_select ON public.setoran_hafalan FOR SELECT
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala','ustadz','mentor'])
         OR public.wali_sees_santri(santri_id));
CREATE POLICY setoran_insert ON public.setoran_hafalan FOR INSERT
  WITH CHECK (public.tpq_has_role(tpq_id, ARRAY['kepala','ustadz','mentor']));
CREATE POLICY setoran_update ON public.setoran_hafalan FOR UPDATE
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala','ustadz']));
CREATE POLICY setoran_delete ON public.setoran_hafalan FOR DELETE
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala']));

-- Tagihan infaq
CREATE POLICY tagihan_select ON public.tagihan_infaq FOR SELECT
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala'])
         OR public.wali_sees_santri(santri_id));
CREATE POLICY tagihan_kepala_write ON public.tagihan_infaq FOR ALL
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala']))
  WITH CHECK (public.tpq_has_role(tpq_id, ARRAY['kepala']));

-- Kas: kepala/bendahara only
CREATE POLICY kas_kepala_all ON public.kas_tpq FOR ALL
  USING (public.tpq_has_role(tpq_id, ARRAY['kepala']))
  WITH CHECK (public.tpq_has_role(tpq_id, ARRAY['kepala']));

-- 4. register_tpq: create (or reclaim, for its creator) a TPQ + kepala membership
CREATE OR REPLACE FUNCTION public.register_tpq(
  p_kode TEXT,
  p_nama TEXT,
  p_nama_kepala TEXT DEFAULT NULL,
  p_alamat TEXT DEFAULT NULL,
  p_metode TEXT DEFAULT 'IQRO',
  p_infaq INTEGER DEFAULT 0
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_email TEXT := COALESCE(auth.jwt() ->> 'email', '');
  v_kode TEXT := upper(trim(p_kode));
  v_tpq public.tpq_institutions;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'BELUM_LOGIN');
  END IF;
  IF v_kode = '' OR COALESCE(trim(p_nama), '') = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'DATA_TIDAK_LENGKAP');
  END IF;

  SELECT * INTO v_tpq FROM public.tpq_institutions WHERE kode_tpq = v_kode;
  IF FOUND THEN
    IF v_tpq.created_by IS DISTINCT FROM v_uid
       AND NOT public.tpq_has_role(v_tpq.id, ARRAY['kepala']) THEN
      RETURN jsonb_build_object('ok', false, 'error', 'KODE_TERPAKAI');
    END IF;
  ELSE
    INSERT INTO public.tpq_institutions
      (kode_tpq, nama_tpq, nama_kepala_tpq, alamat, metode_bacaan_default,
       nominal_infaq_default, created_by)
    VALUES (v_kode, trim(p_nama), NULLIF(trim(p_nama_kepala), ''), NULLIF(trim(p_alamat), ''),
            COALESCE(p_metode, 'IQRO'), COALESCE(p_infaq, 0), v_uid)
    RETURNING * INTO v_tpq;
  END IF;

  INSERT INTO public.tpq_memberships (tpq_id, user_id, email, role, display_name)
  VALUES (v_tpq.id, v_uid, v_email, 'kepala',
          COALESCE(NULLIF(trim(p_nama_kepala), ''), NULLIF(v_email, ''), 'Kepala TPQ'))
  ON CONFLICT DO NOTHING;

  RETURN jsonb_build_object('ok', true, 'tpq_id', v_tpq.id,
                            'kode_tpq', v_tpq.kode_tpq, 'nama_tpq', v_tpq.nama_tpq);
END;
$$;

-- 5. join_tpq: Ustadz / Wali join with Kode Lembaga + registered WhatsApp number
CREATE OR REPLACE FUNCTION public.join_tpq(p_kode TEXT, p_role TEXT, p_no_wa TEXT)
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_email TEXT := COALESCE(auth.jwt() ->> 'email', '');
  v_wa TEXT := public.qaluna_norm_wa(p_no_wa);
  v_tpq public.tpq_institutions;
  v_fails INTEGER;
  v_linked INTEGER := 0;
  r RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'BELUM_LOGIN');
  END IF;
  IF p_role NOT IN ('ustadz', 'wali') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'PERAN_TIDAK_VALID');
  END IF;

  SELECT count(*) INTO v_fails FROM public.tpq_join_attempts
  WHERE user_id = v_uid AND created_at > now() - interval '1 hour';
  IF v_fails >= 10 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'TERLALU_BANYAK_PERCOBAAN');
  END IF;

  IF length(v_wa) < 10 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'NOMOR_WA_TIDAK_VALID');
  END IF;

  SELECT * INTO v_tpq FROM public.tpq_institutions WHERE kode_tpq = upper(trim(p_kode));
  IF NOT FOUND THEN
    INSERT INTO public.tpq_join_attempts (user_id) VALUES (v_uid);
    RETURN jsonb_build_object('ok', false, 'error', 'KODE_TIDAK_DITEMUKAN');
  END IF;

  IF p_role = 'wali' THEN
    FOR r IN
      SELECT s.id, s.nama_wali FROM public.santri s
      WHERE s.tpq_id = v_tpq.id AND s.is_active
        AND public.qaluna_norm_wa(s.no_wa_wali) = v_wa
    LOOP
      INSERT INTO public.tpq_memberships
        (tpq_id, user_id, email, role, display_name, no_wa, santri_id)
      VALUES (v_tpq.id, v_uid, v_email, 'wali', r.nama_wali, v_wa, r.id)
      ON CONFLICT DO NOTHING;
      v_linked := v_linked + 1;
    END LOOP;
  ELSE
    FOR r IN
      SELECT u.id, u.nama FROM public.ustadz u
      WHERE u.tpq_id = v_tpq.id AND u.is_active
        AND public.qaluna_norm_wa(u.no_wa) = v_wa
    LOOP
      INSERT INTO public.tpq_memberships
        (tpq_id, user_id, email, role, display_name, no_wa, ustadz_id)
      VALUES (v_tpq.id, v_uid, v_email, 'ustadz', r.nama, v_wa, r.id)
      ON CONFLICT DO NOTHING;
      v_linked := v_linked + 1;
    END LOOP;
  END IF;

  IF v_linked = 0 THEN
    INSERT INTO public.tpq_join_attempts (user_id) VALUES (v_uid);
    RETURN jsonb_build_object('ok', false, 'error', 'NOMOR_TIDAK_TERDAFTAR');
  END IF;

  RETURN jsonb_build_object('ok', true, 'tpq_id', v_tpq.id, 'kode_tpq', v_tpq.kode_tpq,
                            'nama_tpq', v_tpq.nama_tpq, 'linked', v_linked);
END;
$$;

REVOKE ALL ON FUNCTION public.register_tpq(TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.join_tpq(TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.register_tpq(TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.join_tpq(TEXT, TEXT, TEXT) TO authenticated;
