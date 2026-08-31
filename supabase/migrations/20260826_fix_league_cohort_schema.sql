-- ─────────────────────────────────────────────────────────────────────────────
-- Just One+ — Schema & RPC Remediation: Fix League Cohort Schema Mismatch & Security Hardening
-- Migration: 20260826_fix_league_cohort_schema
-- Tarih: 2026-08-26
--
-- Kapsam:
-- 1. league_cohorts tablosunun eksiksiz varlığının garanti edilmesi
-- 2. league_memberships tablosuna eksik cohort_id ve diğer kolonların eklenmesi (ALTER TABLE IF NOT EXISTS)
-- 3. league_memberships ve league_cohorts RLS politikalarının onarılması
-- 4. get_user_league_status RPC fonksiyonunun cohort_id NULL senaryolarına karşı toleranslı hale getirilmesi (BOLA korumalı)
-- 5. get_league_leaderboard RPC'sinin lig üyeliği doğrulama ve BOLA/IDOR korumaları ile tanımlanması (DROP IF EXISTS ile)
-- 6. get_league_cohort_leaderboard RPC'sine sıkı BOLA/IDOR (p_user_id = auth.uid()) yetki kontrolü eklenmesi
-- 7. get_performance_history RPC'sinin dinamik cohort_total hesaplamasıyla onarılması
-- ─────────────────────────────────────────────────────────────────────────────

-- ═════════════════════════════════════════════════════════════════════════════
-- 1. TABLO VE KOLON YAPISININ GARANTİ EDİLMESİ
-- ═════════════════════════════════════════════════════════════════════════════

-- A) league_cohorts tablosu
CREATE TABLE IF NOT EXISTS public.league_cohorts (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  league_id       SMALLINT NOT NULL REFERENCES public.leagues(id),
  season_id       INT REFERENCES public.seasons(id),
  week_key        TEXT NOT NULL,
  cohort_index    SMALLINT NOT NULL DEFAULT 1,
  member_count    SMALLINT NOT NULL DEFAULT 0,
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT uq_cohort UNIQUE (league_id, week_key, cohort_index)
);

-- B) league_memberships tablosu kolon güncellemeleri
ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS cohort_id UUID REFERENCES public.league_cohorts(id);

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS league_id SMALLINT REFERENCES public.leagues(id);

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS season_id INT REFERENCES public.seasons(id);

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS joined_at TIMESTAMPTZ NOT NULL DEFAULT now();

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS final_rank SMALLINT;

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS final_score NUMERIC(10,2);

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS promoted BOOLEAN DEFAULT FALSE;

ALTER TABLE public.league_memberships
  ADD COLUMN IF NOT EXISTS relegated BOOLEAN DEFAULT FALSE;

-- C) İndeksler
CREATE INDEX IF NOT EXISTS idx_membership_cohort ON public.league_memberships(cohort_id);
CREATE INDEX IF NOT EXISTS idx_membership_league_week ON public.league_memberships(league_id, week_key);
CREATE INDEX IF NOT EXISTS idx_cohorts_week ON public.league_cohorts(week_key, league_id);
CREATE INDEX IF NOT EXISTS idx_cohorts_active ON public.league_cohorts(is_active) WHERE is_active = TRUE;


-- ═════════════════════════════════════════════════════════════════════════════
-- 2. RLS POLİTİKALARININ ONARILMASI
-- ═════════════════════════════════════════════════════════════════════════════

-- league_cohorts RLS
ALTER TABLE public.league_cohorts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Authenticated can read cohorts" ON public.league_cohorts;
DROP POLICY IF EXISTS "Anyone can read cohorts" ON public.league_cohorts;

CREATE POLICY "Authenticated can read cohorts"
  ON public.league_cohorts FOR SELECT
  TO authenticated
  USING (TRUE);

-- league_memberships RLS
ALTER TABLE public.league_memberships ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Users can view own memberships" ON public.league_memberships;
DROP POLICY IF EXISTS "Users can view cohort memberships" ON public.league_memberships;
DROP POLICY IF EXISTS "Authenticated can view league memberships" ON public.league_memberships;

-- Kendi üyeliğini okuma
CREATE POLICY "Users can view own memberships"
  ON public.league_memberships FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

-- Cohort veya lig üyelerini okuma (sıralama ve lig görünümü için)
CREATE POLICY "Users can view cohort memberships"
  ON public.league_memberships FOR SELECT
  TO authenticated
  USING (
    (cohort_id IS NOT NULL AND cohort_id IN (
      SELECT lm.cohort_id FROM public.league_memberships lm
      WHERE lm.user_id = auth.uid() AND lm.cohort_id IS NOT NULL
    ))
    OR
    (league_id IN (
      SELECT lm.league_id FROM public.league_memberships lm
      WHERE lm.user_id = auth.uid() AND lm.week_key = league_memberships.week_key
    ))
  );


-- ═════════════════════════════════════════════════════════════════════════════
-- 3. get_user_league_status RPC GÜNCELLEMESİ (BOLA / IDOR Korumalı)
-- ═════════════════════════════════════════════════════════════════════════════

DROP FUNCTION IF EXISTS public.get_user_league_status(UUID);

CREATE OR REPLACE FUNCTION public.get_user_league_status(p_user_id UUID)
RETURNS JSONB AS $$
DECLARE
  v_week_key     TEXT;
  v_profile      RECORD;
  v_membership   RECORD;
  v_league       RECORD;
  v_score        RECORD;
  v_cohort_rank  INT;
  v_cohort_total INT;
  v_season       RECORD;
BEGIN
  -- BOLA / IDOR Koruması: Kullanıcı sadece kendi lig durumunu sorgulayabilir
  IF p_user_id <> auth.uid() AND current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    RAISE EXCEPTION 'Unauthorized: You can only view your own stats';
  END IF;

  v_week_key := public.get_current_week_key();

  -- Profil bilgisi
  SELECT league_status, placement_start_date
  INTO v_profile
  FROM public.profiles
  WHERE id = p_user_id;

  -- Placement durumunda ise
  IF v_profile.league_status = 'placement' THEN
    SELECT total_score, breakdown INTO v_score
    FROM public.weekly_scores
    WHERE user_id = p_user_id AND week_key = v_week_key;

    RETURN jsonb_build_object(
      'status', 'placement',
      'placement_start', v_profile.placement_start_date,
      'days_remaining', GREATEST(7 - (CURRENT_DATE - v_profile.placement_start_date), 0),
      'current_score', COALESCE(v_score.total_score, 0),
      'breakdown', COALESCE(v_score.breakdown, '{}'::JSONB)
    );
  END IF;

  -- Aktif lig üyeliği
  SELECT * INTO v_membership
  FROM public.league_memberships
  WHERE user_id = p_user_id AND week_key = v_week_key;

  IF v_membership IS NULL THEN
    RETURN jsonb_build_object('status', 'no_membership');
  END IF;

  -- Lig bilgisi
  SELECT * INTO v_league
  FROM public.leagues
  WHERE id = v_membership.league_id;

  -- Haftalık skor
  SELECT total_score, breakdown INTO v_score
  FROM public.weekly_scores
  WHERE user_id = p_user_id AND week_key = v_week_key;

  -- Cohort veya lig içi sıralama (cohort_id varsa cohort bazlı, yoksa lig bazlı)
  IF v_membership.cohort_id IS NOT NULL THEN
    SELECT
      COUNT(*) FILTER (WHERE ws.total_score > COALESCE(v_score.total_score, 0)) + 1,
      COUNT(*)
    INTO v_cohort_rank, v_cohort_total
    FROM public.league_memberships lm
    LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
    WHERE lm.cohort_id = v_membership.cohort_id;
  ELSE
    SELECT
      COUNT(*) FILTER (WHERE ws.total_score > COALESCE(v_score.total_score, 0)) + 1,
      COUNT(*)
    INTO v_cohort_rank, v_cohort_total
    FROM public.league_memberships lm
    LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
    WHERE lm.league_id = v_membership.league_id AND lm.week_key = v_week_key;
  END IF;

  -- Aktif sezon
  SELECT season_number, weeks_elapsed INTO v_season
  FROM public.seasons WHERE is_active = TRUE LIMIT 1;

  RETURN jsonb_build_object(
    'status', 'active',
    'league', jsonb_build_object(
      'id', v_league.id,
      'name', v_league.name,
      'display_name', v_league.display_name,
      'tier', v_league.tier,
      'color_hex', v_league.color_hex,
      'icon_name', v_league.icon_name,
      'promote_top', v_league.promote_top,
      'relegate_bottom', v_league.relegate_bottom
    ),
    'cohort_id', v_membership.cohort_id,
    'cohort_rank', COALESCE(v_cohort_rank, 1),
    'cohort_total', COALESCE(v_cohort_total, 1),
    'score', COALESCE(v_score.total_score, 0),
    'breakdown', COALESCE(v_score.breakdown, '{}'::JSONB),
    'week_key', v_week_key,
    'season_number', COALESCE(v_season.season_number, 1),
    'season_weeks_elapsed', COALESCE(v_season.weeks_elapsed, 0),
    'is_in_promotion_zone', COALESCE(v_cohort_rank, 1) <= v_league.promote_top AND v_league.promote_top > 0,
    'is_in_relegation_zone', COALESCE(v_cohort_rank, 1) > (COALESCE(v_cohort_total, 1) - v_league.relegate_bottom) AND v_league.relegate_bottom > 0
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

REVOKE EXECUTE ON FUNCTION public.get_user_league_status FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_user_league_status TO authenticated, service_role;


-- ═════════════════════════════════════════════════════════════════════════════
-- 4. get_league_leaderboard RPC TANIMI (BOLA / IDOR & Yetki Korumalı)
-- ═════════════════════════════════════════════════════════════════════════════

DROP FUNCTION IF EXISTS public.get_league_leaderboard(INT, TEXT);
DROP FUNCTION IF EXISTS public.get_league_leaderboard(INT);
DROP FUNCTION IF EXISTS public.get_league_leaderboard;

CREATE OR REPLACE FUNCTION public.get_league_leaderboard(
  p_league_id INT,
  p_week_key  TEXT DEFAULT NULL
)
RETURNS TABLE(
  user_id     UUID,
  full_name   TEXT,
  is_masked   BOOLEAN,
  score       NUMERIC,
  rank        BIGINT,
  breakdown   JSONB,
  is_current  BOOLEAN
) AS $$
DECLARE
  v_week_key  TEXT;
  v_user_id   UUID;
  v_cohort_id UUID;
BEGIN
  v_week_key := COALESCE(p_week_key, public.get_current_week_key());
  v_user_id := auth.uid();

  -- BOLA / IDOR Kontrolü: Giriş yapmış kullanıcı sadece üyesi olduğu ligi görebilir
  IF current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    IF v_user_id IS NULL THEN
      RAISE EXCEPTION 'Unauthorized: Authentication required';
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM public.league_memberships lm
      WHERE lm.user_id = v_user_id
        AND lm.week_key = v_week_key
        AND lm.league_id = p_league_id
    ) THEN
      RAISE EXCEPTION 'Unauthorized: You can only view your own league leaderboard';
    END IF;
  END IF;

  -- Kullanıcının bu haftaki cohort'unu bul (varsa)
  IF v_user_id IS NOT NULL THEN
    SELECT lm.cohort_id INTO v_cohort_id
    FROM public.league_memberships lm
    WHERE lm.user_id = v_user_id AND lm.week_key = v_week_key;
  END IF;

  IF v_cohort_id IS NOT NULL THEN
    -- Kullanıcı bir cohort'a dahilse o cohort'un sıralamasını getir
    RETURN QUERY
    SELECT
      lm.user_id,
      CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
      COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
      COALESCE(ws.total_score, 0)::NUMERIC AS score,
      ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC, lm.joined_at ASC) AS rank,
      COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
      (lm.user_id = v_user_id) AS is_current
    FROM public.league_memberships lm
    JOIN public.profiles p ON p.id = lm.user_id
    LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
    WHERE lm.cohort_id = v_cohort_id
    ORDER BY score DESC, lm.joined_at ASC;
  ELSE
    -- Cohort yoksa lig bazında getir
    RETURN QUERY
    SELECT
      lm.user_id,
      CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
      COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
      COALESCE(ws.total_score, 0)::NUMERIC AS score,
      ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC, lm.joined_at ASC) AS rank,
      COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
      (lm.user_id = v_user_id) AS is_current
    FROM public.league_memberships lm
    JOIN public.profiles p ON p.id = lm.user_id
    LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
    WHERE lm.league_id = p_league_id AND lm.week_key = v_week_key
    ORDER BY score DESC, lm.joined_at ASC;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

REVOKE EXECUTE ON FUNCTION public.get_league_leaderboard FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_league_leaderboard TO authenticated, service_role;


-- ═════════════════════════════════════════════════════════════════════════════
-- 5. get_league_cohort_leaderboard RPC GÜNCELLEMESİ (BOLA / IDOR Korumalı)
-- ═════════════════════════════════════════════════════════════════════════════

DROP FUNCTION IF EXISTS public.get_league_cohort_leaderboard(UUID, TEXT);
DROP FUNCTION IF EXISTS public.get_league_cohort_leaderboard(UUID);
DROP FUNCTION IF EXISTS public.get_league_cohort_leaderboard;

CREATE OR REPLACE FUNCTION public.get_league_cohort_leaderboard(
  p_user_id   UUID,
  p_week_key  TEXT DEFAULT NULL
)
RETURNS TABLE(
  user_id     UUID,
  full_name   TEXT,
  is_masked   BOOLEAN,
  score       NUMERIC,
  rank        BIGINT,
  breakdown   JSONB,
  is_current  BOOLEAN
) AS $$
DECLARE
  v_week_key  TEXT;
  v_cohort_id UUID;
  v_league_id SMALLINT;
BEGIN
  -- BOLA / IDOR Koruması: Kullanıcı sadece kendi cohort liderlik tablosunu sorgulayabilir
  IF p_user_id <> auth.uid() AND current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    RAISE EXCEPTION 'Unauthorized: You can only view your own cohort leaderboard';
  END IF;

  v_week_key := COALESCE(p_week_key, public.get_current_week_key());

  -- Kullanıcının cohort ve lig bilgisini bul
  SELECT lm.cohort_id, lm.league_id INTO v_cohort_id, v_league_id
  FROM public.league_memberships lm
  WHERE lm.user_id = p_user_id AND lm.week_key = v_week_key;

  IF v_cohort_id IS NOT NULL THEN
    RETURN QUERY
    SELECT
      lm.user_id,
      CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
      COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
      COALESCE(ws.total_score, 0)::NUMERIC AS score,
      ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC, lm.joined_at ASC) AS rank,
      COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
      (lm.user_id = p_user_id) AS is_current
    FROM public.league_memberships lm
    JOIN public.profiles p ON p.id = lm.user_id
    LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
    WHERE lm.cohort_id = v_cohort_id
    ORDER BY score DESC, lm.joined_at ASC;
  ELSIF v_league_id IS NOT NULL THEN
    RETURN QUERY
    SELECT
      lm.user_id,
      CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
      COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
      COALESCE(ws.total_score, 0)::NUMERIC AS score,
      ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC, lm.joined_at ASC) AS rank,
      COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
      (lm.user_id = p_user_id) AS is_current
    FROM public.league_memberships lm
    JOIN public.profiles p ON p.id = lm.user_id
    LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
    WHERE lm.league_id = v_league_id AND lm.week_key = v_week_key
    ORDER BY score DESC, lm.joined_at ASC;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

REVOKE EXECUTE ON FUNCTION public.get_league_cohort_leaderboard FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_league_cohort_leaderboard TO authenticated, service_role;


-- ═════════════════════════════════════════════════════════════════════════════
-- 6. get_performance_history RPC GÜNCELLEMESİ (BOLA / IDOR Korumalı)
-- ═════════════════════════════════════════════════════════════════════════════

DROP FUNCTION IF EXISTS public.get_performance_history(INT);
DROP FUNCTION IF EXISTS public.get_performance_history;

CREATE OR REPLACE FUNCTION public.get_performance_history(
  p_season_id INT DEFAULT NULL
)
RETURNS TABLE (
  week_key       TEXT,
  total_score    NUMERIC,
  breakdown      JSONB,
  league_name    TEXT,
  league_tier    INT,
  final_rank     INT,
  cohort_total   INT,
  was_promoted   BOOLEAN,
  was_relegated  BOOLEAN,
  season_number  INT
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    ws.week_key,
    COALESCE(ws.total_score, 0)::NUMERIC AS total_score,
    COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
    l.display_name AS league_name,
    l.tier::INT AS league_tier,
    lm.final_rank::INT,
    COALESCE((
      SELECT COUNT(*)::INT FROM public.league_memberships lm3
      WHERE (lm.cohort_id IS NOT NULL AND lm3.cohort_id = lm.cohort_id)
         OR (lm.cohort_id IS NULL AND lm3.league_id = lm.league_id AND lm3.week_key = ws.week_key)
    ), 0)::INT AS cohort_total,
    COALESCE(lm.promoted, FALSE) AS was_promoted,
    COALESCE(lm.relegated, FALSE) AS was_relegated,
    s.season_number::INT
  FROM weekly_scores ws
  LEFT JOIN league_memberships lm ON lm.user_id = ws.user_id AND lm.week_key = ws.week_key
  LEFT JOIN leagues l ON l.id = lm.league_id
  LEFT JOIN seasons s ON ws.week_key >= s.start_week_key AND ws.week_key <= s.end_week_key
  WHERE ws.user_id = auth.uid()
    AND (p_season_id IS NULL OR s.id = p_season_id)
  ORDER BY ws.week_key ASC;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_performance_history FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_performance_history TO authenticated, service_role;
