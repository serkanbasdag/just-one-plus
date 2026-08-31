-- ─────────────────────────────────────────────────────────────────────────────
-- Just One+ — Security Remediation Phase 2.1: API & Data Integrity Hardening
-- Migration: 20260825_security_phase2_1_fixes
-- Tarih: 2026-08-25
--
-- Kapsam:
-- 1. Profiles INSERT Koruması:
--    - prevent_profile_role_escalation trigger'ı BEFORE INSERT OR UPDATE olayına bağlanarak
--      ilk kayıtta dışarıdan 'role' / 'is_beta_tester' manipülasyonu engellendi.
--
-- 2. RPC BOLA (IDOR) Korumaları:
--    - get_ranking_trend(p_user_id, p_months): Sadece kendi verisini (p_user_id = auth.uid()) okuma kontrolü.
--    - get_user_league_status(p_user_id): Sadece kendi lig durumunu (p_user_id = auth.uid()) okuma kontrolü.
--
-- 3. Veri Bütünlüğü (Data Integrity) Trigger'ı:
--    - workout_sessions için BEFORE INSERT çalışan trg_secure_workout_metrics trigger'ı
--      is_valid_for_streak ve zorunlu alanları sunucu tarafında doğrular ve hesaplar.
-- ─────────────────────────────────────────────────────────────────────────────

-- ═════════════════════════════════════════════════════════════════════════════
-- A. PROFILES INSERT & UPDATE KORUMASI (PREVENT ROLE ESCALATION)
-- ═════════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.prevent_profile_role_escalation()
RETURNS TRIGGER AS $$
BEGIN
  -- İsteği yapan veritabanı rolü service_role değilse:
  IF current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    IF TG_OP = 'INSERT' THEN
      -- İlk kayıtta rol mutlaka 'member', beta tester mutlaka false olmalı
      NEW.role := 'member';
      NEW.is_beta_tester := FALSE;
    ELSIF TG_OP = 'UPDATE' THEN
      -- Güncellemede mevcut roller korunmalı, istemci ezememeli
      NEW.role := OLD.role;
      NEW.is_beta_tester := OLD.is_beta_tester;
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_prevent_profile_role_escalation ON public.profiles;
CREATE TRIGGER trg_prevent_profile_role_escalation
BEFORE INSERT OR UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.prevent_profile_role_escalation();


-- ═════════════════════════════════════════════════════════════════════════════
-- B. RPC BOLA (IDOR) KORUMALARI
-- ═════════════════════════════════════════════════════════════════════════════

-- 1) get_ranking_trend — IDOR Koruması
CREATE OR REPLACE FUNCTION public.get_ranking_trend(
  p_user_id UUID,
  p_months  INT DEFAULT 6
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- BOLA / IDOR Koruması: Kullanıcı sadece kendi istatistiğini sorgulayabilir
  IF p_user_id <> auth.uid() AND current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    RAISE EXCEPTION 'Unauthorized: You can only view your own stats';
  END IF;

  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'month', r.month_str,
        'rank', r.user_rank,
        'score', r.user_score
      ) ORDER BY r.month_str
    )
    FROM (
      SELECT
        TO_CHAR(m.month_date, 'YYYY-MM') AS month_str,
        (
          SELECT COUNT(*) + 1
          FROM (
            SELECT ws2.user_id, SUM(ws2.estimated_calories) AS total_score
            FROM public.workout_sessions ws2
            WHERE EXTRACT(YEAR FROM ws2.metric_date) = EXTRACT(YEAR FROM m.month_date)
              AND EXTRACT(MONTH FROM ws2.metric_date) = EXTRACT(MONTH FROM m.month_date)
            GROUP BY ws2.user_id
            HAVING SUM(ws2.estimated_calories) > (
              SELECT COALESCE(SUM(ws3.estimated_calories), 0)
              FROM public.workout_sessions ws3
              WHERE ws3.user_id = p_user_id
                AND EXTRACT(YEAR FROM ws3.metric_date) = EXTRACT(YEAR FROM m.month_date)
                AND EXTRACT(MONTH FROM ws3.metric_date) = EXTRACT(MONTH FROM m.month_date)
            )
          ) better
        )::int AS user_rank,
        (
          SELECT COALESCE(SUM(ws4.estimated_calories), 0)::int
          FROM public.workout_sessions ws4
          WHERE ws4.user_id = p_user_id
            AND EXTRACT(YEAR FROM ws4.metric_date) = EXTRACT(YEAR FROM m.month_date)
            AND EXTRACT(MONTH FROM ws4.metric_date) = EXTRACT(MONTH FROM m.month_date)
        ) AS user_score
      FROM (
        SELECT generate_series(
          DATE_TRUNC('month', CURRENT_DATE - (p_months || ' months')::interval),
          DATE_TRUNC('month', CURRENT_DATE),
          '1 month'::interval
        )::date AS month_date
      ) m
    ) r
    WHERE r.user_score > 0
  ), '[]'::jsonb);
END;
$$;


-- 2) get_user_league_status — IDOR Koruması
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

  -- Cohort içi sıralama
  SELECT
    COUNT(*) FILTER (WHERE ws.total_score > COALESCE(v_score.total_score, 0)) + 1,
    COUNT(*)
  INTO v_cohort_rank, v_cohort_total
  FROM public.league_memberships lm
  LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
  WHERE lm.cohort_id = v_membership.cohort_id;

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
    'cohort_rank', v_cohort_rank,
    'cohort_total', v_cohort_total,
    'score', COALESCE(v_score.total_score, 0),
    'breakdown', COALESCE(v_score.breakdown, '{}'::JSONB),
    'week_key', v_week_key,
    'season_number', COALESCE(v_season.season_number, 1),
    'season_weeks_elapsed', COALESCE(v_season.weeks_elapsed, 0),
    'is_in_promotion_zone', v_cohort_rank <= v_league.promote_top AND v_league.promote_top > 0,
    'is_in_relegation_zone', v_cohort_rank > (v_cohort_total - v_league.relegate_bottom) AND v_league.relegate_bottom > 0
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ═════════════════════════════════════════════════════════════════════════════
-- C. VERİ BÜTÜNLÜĞÜ (DATA INTEGRITY) TRIGGER'I: WORKOUT SESSIONS
-- ═════════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_secure_workout_metrics()
RETURNS TRIGGER AS $$
BEGIN
  -- 1) user_id güvenliği: service_role değilse auth.uid() zorunlu kılınır
  IF current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    NEW.user_id := auth.uid();
  END IF;

  -- 2) is_valid_for_streak hesaplaması: İstemcinin gönderdiği değere güvenilmez
  -- Streak geçerliliği için en az 10 dakika (600 saniye) ve en az 1 tamamlanmış egzersiz şarttır
  NEW.is_valid_for_streak := (
    COALESCE(NEW.total_duration_seconds, 0) >= 600 AND
    COALESCE(NEW.completed_exercise_count, 0) >= 1
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_secure_workout_metrics ON public.workout_sessions;
CREATE TRIGGER trg_secure_workout_metrics
BEFORE INSERT ON public.workout_sessions
FOR EACH ROW
EXECUTE FUNCTION public.trg_secure_workout_metrics();
