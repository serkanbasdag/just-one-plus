-- ─────────────────────────────────────────────────────
-- Just One+ — Goals & Smart Summary Migration (v2)
-- Migration: 20260514_add_goals_and_smart_summary
--
-- 1) user_stats: workout_target_minutes, calorie_target_kcal
-- 2) workout_sessions: rpe_level, heart_rate_avg, metric_date
-- 3) timer_sessions: estimated_calories, rpe_level, heart_rate_avg, metric_date
-- 4) DRY: Tek ortak fonksiyon update_user_daily_metrics()
-- 5) Thin trigger wrapper'lar → workout + timer
-- 6) activity_logs_view: timer estimated_calories sütununa geçiş
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) user_stats — Kişisel hedef sütunları
-- ═══════════════════════════════════════════════════

ALTER TABLE public.user_stats
  ADD COLUMN IF NOT EXISTS workout_target_minutes INT NOT NULL DEFAULT 60;

ALTER TABLE public.user_stats
  ADD COLUMN IF NOT EXISTS calorie_target_kcal INT NOT NULL DEFAULT 500;

-- ═══════════════════════════════════════════════════
-- 2) workout_sessions — RPE + Nabız + metric_date
-- metric_date: Flutter cihaz yerel tarihi (timezone-agnostic)
-- ═══════════════════════════════════════════════════

ALTER TABLE public.workout_sessions
  ADD COLUMN IF NOT EXISTS rpe_level TEXT DEFAULT NULL;

ALTER TABLE public.workout_sessions
  ADD COLUMN IF NOT EXISTS heart_rate_avg INT DEFAULT NULL;

ALTER TABLE public.workout_sessions
  ADD COLUMN IF NOT EXISTS metric_date DATE DEFAULT CURRENT_DATE;

-- ═══════════════════════════════════════════════════
-- 3) timer_sessions — Kalori + RPE + Nabız + metric_date
-- metric_date: Flutter cihaz yerel tarihi (timezone-agnostic)
-- ═══════════════════════════════════════════════════

ALTER TABLE public.timer_sessions
  ADD COLUMN IF NOT EXISTS estimated_calories INT NOT NULL DEFAULT 0;

ALTER TABLE public.timer_sessions
  ADD COLUMN IF NOT EXISTS rpe_level TEXT DEFAULT NULL;

ALTER TABLE public.timer_sessions
  ADD COLUMN IF NOT EXISTS heart_rate_avg INT DEFAULT NULL;

ALTER TABLE public.timer_sessions
  ADD COLUMN IF NOT EXISTS metric_date DATE DEFAULT CURRENT_DATE;

-- ═══════════════════════════════════════════════════
-- 4) DRY: Tek ortak fonksiyon — update_user_daily_metrics
--
-- Hem workout hem timer trigger'ları bu fonksiyonu çağırır.
-- Algoritma tek yerde tanımlıdır; güncelleme tek noktadan yapılır.
--
-- ✅ Timezone-agnostic: Flutter'dan gelen metric_date kullanılır.
--    Artık AT TIME ZONE 'Europe/Istanbul' yok.
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.update_user_daily_metrics(
  p_user_id UUID,
  p_date    DATE
)
RETURNS VOID AS $$
DECLARE
  v_total_mins    INT;
  v_total_cals    INT;
  v_workout_goal  INT;
  v_cal_goal      INT;
BEGIN
  -- Bugünkü toplam süre (dk) ve kaloriyi hesapla (iki tablodan)
  SELECT
    COALESCE(SUM(total_duration_seconds) / 60, 0)::INT,
    COALESCE(SUM(estimated_calories), 0)::INT
  INTO v_total_mins, v_total_cals
  FROM (
    SELECT total_duration_seconds, estimated_calories
    FROM public.workout_sessions
    WHERE user_id = p_user_id
      AND metric_date = p_date
    UNION ALL
    SELECT total_duration_seconds, estimated_calories
    FROM public.timer_sessions
    WHERE user_id = p_user_id
      AND metric_date = p_date
  ) combined;

  -- Hedefleri user_stats'tan çek
  SELECT
    COALESCE(workout_target_minutes, 60),
    COALESCE(calorie_target_kcal, 500)
  INTO v_workout_goal, v_cal_goal
  FROM public.user_stats
  WHERE user_id = p_user_id;

  -- Hedef bulunamazsa varsayılan
  IF v_workout_goal IS NULL THEN v_workout_goal := 60; END IF;
  IF v_cal_goal IS NULL THEN v_cal_goal := 500; END IF;

  -- daily_user_metrics'e UPSERT
  INSERT INTO public.daily_user_metrics (
    user_id, metric_date,
    workout_minutes, workout_goal,
    calories_burned, calories_goal
  ) VALUES (
    p_user_id, p_date,
    v_total_mins, v_workout_goal,
    v_total_cals, v_cal_goal
  )
  ON CONFLICT (user_id, metric_date)
  DO UPDATE SET
    workout_minutes = EXCLUDED.workout_minutes,
    workout_goal    = EXCLUDED.workout_goal,
    calories_burned = EXCLUDED.calories_burned,
    calories_goal   = EXCLUDED.calories_goal,
    updated_at      = now();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ═══════════════════════════════════════════════════
-- 5) Thin Trigger Wrappers
-- Her trigger sadece ortak fonksiyonu çağırır (DRY).
-- ═══════════════════════════════════════════════════

-- ── Workout trigger ──

DROP TRIGGER IF EXISTS trg_workout_sync_daily_metrics ON public.workout_sessions;
DROP FUNCTION IF EXISTS public.sync_workout_to_daily_metrics();

CREATE OR REPLACE FUNCTION public.trg_workout_sync_fn()
RETURNS TRIGGER AS $$
BEGIN
  -- metric_date Flutter'dan gelir; null ise fallback CURRENT_DATE
  PERFORM public.update_user_daily_metrics(
    NEW.user_id,
    COALESCE(NEW.metric_date, CURRENT_DATE)
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_workout_sync_daily_metrics
  AFTER INSERT ON public.workout_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_workout_sync_fn();

-- ── Timer trigger ──

DROP TRIGGER IF EXISTS trg_timer_sync_daily_metrics ON public.timer_sessions;
DROP FUNCTION IF EXISTS public.sync_timer_to_daily_metrics();

CREATE OR REPLACE FUNCTION public.trg_timer_sync_fn()
RETURNS TRIGGER AS $$
BEGIN
  -- metric_date Flutter'dan gelir; null ise fallback CURRENT_DATE
  PERFORM public.update_user_daily_metrics(
    NEW.user_id,
    COALESCE(NEW.metric_date, CURRENT_DATE)
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_timer_sync_daily_metrics
  AFTER INSERT ON public.timer_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_timer_sync_fn();

-- ═══════════════════════════════════════════════════
-- 6) activity_logs_view — Timer kalori sütun güncellemesi
-- Timer bölümünde inline dk*7 yerine estimated_calories
-- sütunu kullanılır.
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE VIEW public.activity_logs_view AS

-- ── Timer Sessions ──
SELECT
  id,
  user_id,
  'timer'::text                     AS activity_type,
  module_type                       AS activity_subtype,
  COALESCE(
    CASE module_type
      WHEN 'amrap'   THEN 'AMRAP'
      WHEN 'forTime' THEN 'For Time'
      WHEN 'emom'    THEN 'EMOM'
      WHEN 'tabata'  THEN 'Tabata'
    END,
    'Timer'
  )                                 AS display_name,
  total_duration_seconds,
  round_count                       AS primary_metric,
  0::double precision               AS total_volume,
  0                                 AS exercise_count,
  -- Artık DB sütunundan okuyor (eski: dk * 7 inline hesap)
  COALESCE(estimated_calories, 0)   AS estimated_calories,
  config                            AS detail_data,
  round_logs                        AS detail_logs,
  rpe_level                         AS difficulty,
  created_at                        AS completed_at,
  created_at

FROM public.timer_sessions

UNION ALL

-- ── Workout Sessions ──
SELECT
  id,
  user_id,
  'workout'::text                   AS activity_type,
  source_type                       AS activity_subtype,
  workout_name                      AS display_name,
  total_duration_seconds,
  completed_exercise_count          AS primary_metric,
  total_volume_kg                   AS total_volume,
  exercise_count,
  estimated_calories,
  exercise_results                  AS detail_data,
  exercises_data                    AS detail_logs,
  difficulty,
  completed_at,
  created_at

FROM public.workout_sessions;
