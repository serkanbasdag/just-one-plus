-- ─────────────────────────────────────────────────────
-- Just One+ — User Measurements, Leaderboard & Profile Stats
-- Ölçüm geçmişi tablosu, profil istatistikleri ve
-- liderlik tablosu RPC fonksiyonları.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. profiles — Gizlilik Sütunu Ekleme
-- Liderlik tablosunda isim maskeleme kontrolü.
-- ══════════════════════════════════════════════════════
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_privacy_enabled BOOLEAN NOT NULL DEFAULT FALSE;

-- ══════════════════════════════════════════════════════
-- 2. profiles — Leaderboard İçin Read Policy
-- Tüm authenticated kullanıcılar, diğer kullanıcıların
-- first_name, last_name, is_privacy_enabled alanlarını
-- okuyabilir (liderlik tablosu için gerekli).
-- ══════════════════════════════════════════════════════
CREATE POLICY "Authenticated users can view all profiles for leaderboard"
  ON public.profiles FOR SELECT
  USING (auth.role() = 'authenticated');

-- Mevcut kısıtlayıcı policy'yi kaldır (sadece kendi profilini görme)
-- çünkü yeni policy tüm authenticated kullanıcıları kapsar.
DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;

-- ══════════════════════════════════════════════════════
-- 3. TABLO: user_measurements — Ölçüm Geçmişi
-- Her ölçüm girişi tarihsel bir kayıt olarak saklanır.
-- user_stats sadece mevcut durumu tutar;
-- bu tablo tüm geçmişi tutar (trend/grafik için).
-- ══════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.user_measurements (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  measured_at     TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Temel Ölçümler
  height_cm       NUMERIC(5,1),
  weight_kg       NUMERIC(5,1) NOT NULL,

  -- Üst Vücut
  neck_cm         NUMERIC(5,1),
  chest_cm        NUMERIC(5,1),
  shoulder_cm     NUMERIC(5,1),
  waist_cm        NUMERIC(5,1),
  hip_cm          NUMERIC(5,1),
  right_arm_cm    NUMERIC(5,1),
  left_arm_cm     NUMERIC(5,1),
  right_wrist_cm  NUMERIC(5,1),
  left_wrist_cm   NUMERIC(5,1),

  -- Alt Vücut
  right_thigh_cm  NUMERIC(5,1),
  left_thigh_cm   NUMERIC(5,1),
  right_calf_cm   NUMERIC(5,1),
  left_calf_cm    NUMERIC(5,1),

  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Performans indexleri
CREATE INDEX IF NOT EXISTS idx_um_user_date
  ON public.user_measurements (user_id, measured_at DESC);

-- ══════════════════════════════════════════════════════
-- 4. RLS — user_measurements
-- ══════════════════════════════════════════════════════
ALTER TABLE public.user_measurements ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own measurements"
  ON public.user_measurements FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own measurements"
  ON public.user_measurements FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own measurements"
  ON public.user_measurements FOR DELETE
  USING (auth.uid() = user_id);

-- ══════════════════════════════════════════════════════
-- 5. RPC: get_profile_stats
-- Tek kullanıcının workout_sessions aggregate'i.
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.get_profile_stats(p_user_id UUID)
RETURNS TABLE(
  total_workouts   BIGINT,
  total_calories   BIGINT,
  total_duration_minutes BIGINT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    COUNT(*)::BIGINT                                           AS total_workouts,
    COALESCE(SUM(ws.estimated_calories), 0)::BIGINT            AS total_calories,
    COALESCE(SUM(ws.total_duration_seconds) / 60, 0)::BIGINT   AS total_duration_minutes
  FROM public.workout_sessions ws
  WHERE ws.user_id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ══════════════════════════════════════════════════════
-- 6. RPC: get_leaderboard
-- Periyot bazlı liderlik tablosu.
-- Puan formülü: antrenman*50 + dakika*2 + kalori*0.1
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.get_leaderboard(
  p_period TEXT,          -- 'monthly', 'yearly', 'allTime'
  p_date   TEXT DEFAULT NULL  -- 'YYYY-MM' veya 'YYYY'
)
RETURNS TABLE(
  user_id         UUID,
  full_name       TEXT,
  is_masked       BOOLEAN,
  score           BIGINT,
  rank            BIGINT,
  workout_count   BIGINT,
  total_minutes   BIGINT
) AS $$
BEGIN
  RETURN QUERY
  WITH filtered AS (
    SELECT
      ws.user_id AS uid,
      COUNT(*)::BIGINT AS wcount,
      COALESCE(SUM(ws.total_duration_seconds) / 60, 0)::BIGINT AS mins,
      COALESCE(SUM(ws.estimated_calories), 0)::BIGINT AS cals
    FROM public.workout_sessions ws
    WHERE
      CASE
        WHEN p_period = 'monthly' AND p_date IS NOT NULL THEN
          to_char(ws.completed_at, 'YYYY-MM') = p_date
        WHEN p_period = 'yearly' AND p_date IS NOT NULL THEN
          to_char(ws.completed_at, 'YYYY') = p_date
        ELSE TRUE
      END
    GROUP BY ws.user_id
  )
  SELECT
    f.uid                                                       AS user_id,
    CONCAT(p.first_name, ' ', p.last_name)::TEXT                AS full_name,
    COALESCE(p.is_privacy_enabled, FALSE)                       AS is_masked,
    (f.wcount * 50 + f.mins * 2 + (f.cals * 0.1)::BIGINT)      AS score,
    ROW_NUMBER() OVER (
      ORDER BY (f.wcount * 50 + f.mins * 2 + (f.cals * 0.1)::BIGINT) DESC
    )                                                           AS rank,
    f.wcount                                                    AS workout_count,
    f.mins                                                      AS total_minutes
  FROM filtered f
  JOIN public.profiles p ON p.id = f.uid
  ORDER BY score DESC
  LIMIT 100;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
