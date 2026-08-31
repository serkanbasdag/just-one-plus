-- ─────────────────────────────────────────────────────
-- Just One+ — Trigger-Cascade Çakışması Düzeltmesi
-- Hesap silme sırasında trigger'ların hayalet kullanıcı için
-- INSERT denemesini engelleyen guard clause ekler.
--
-- Tarih : 2026-07-29
-- Etki  : 3 trigger fonksiyonu
-- ─────────────────────────────────────────────────────

BEGIN;

-- ═══════════════════════════════════════════════════════
-- 1. sync_water_to_daily_metrics — Su tüketimi trigger'ı
-- ═══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.sync_water_to_daily_metrics()
RETURNS TRIGGER AS $$
DECLARE
  v_user_id      UUID;
  v_date         DATE;
  v_total_liters NUMERIC(4,2);
  v_water_goal   NUMERIC(4,2);
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date := (OLD.consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE;
  ELSE
    v_user_id := NEW.user_id;
    v_date := (NEW.consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE;
  END IF;

  -- GUARD: Kullanıcı hâlâ var mı? (CASCADE silme sırasında yoksa dur)
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = v_user_id) THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
  END IF;

  SELECT COALESCE(SUM(amount_ml)::NUMERIC / 1000.0, 0.0)::NUMERIC(4,2)
  INTO v_total_liters
  FROM public.water_consumption_logs
  WHERE user_id = v_user_id
    AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_date;

  SELECT COALESCE(water_target_ml, 3000)::NUMERIC / 1000.0
  INTO v_water_goal
  FROM public.user_stats
  WHERE user_id = v_user_id;

  IF v_water_goal IS NULL THEN
    v_water_goal := 3.0;
  END IF;

  INSERT INTO public.daily_user_metrics (user_id, metric_date, water_liters, water_goal)
  VALUES (v_user_id, v_date, v_total_liters, v_water_goal)
  ON CONFLICT (user_id, metric_date)
  DO UPDATE SET
    water_liters = EXCLUDED.water_liters,
    updated_at = now();

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ═══════════════════════════════════════════════════════
-- 2. update_user_daily_metrics — Workout/Timer ortak fonksiyonu
-- ═══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.update_user_daily_metrics(
  p_user_id UUID,
  p_date DATE
)
RETURNS VOID AS $$
DECLARE
  v_total_mins INT;
  v_total_cals INT;
  v_workout_goal INT;
  v_cal_goal INT;
BEGIN
  -- GUARD: Kullanıcı hâlâ var mı? (CASCADE silme sırasında yoksa dur)
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_user_id) THEN
    RETURN;
  END IF;

  SELECT
    COALESCE(SUM(CASE WHEN total_duration_seconds > 0
                      THEN CEIL(total_duration_seconds / 60.0)
                      ELSE 0 END), 0)::INT,
    COALESCE(SUM(COALESCE(estimated_calories, 0)), 0)::INT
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

  SELECT
    COALESCE(workout_target_minutes, 60),
    COALESCE(calorie_target_kcal, 500)
  INTO v_workout_goal, v_cal_goal
  FROM public.user_stats
  WHERE user_id = p_user_id;

  IF v_workout_goal IS NULL THEN v_workout_goal := 60; END IF;
  IF v_cal_goal IS NULL THEN v_cal_goal := 500; END IF;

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


-- ═══════════════════════════════════════════════════════
-- 3. trg_workout_sync_fn — Workout trigger wrapper
-- ═══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_workout_sync_fn()
RETURNS TRIGGER AS $$
BEGIN
  PERFORM public.update_user_daily_metrics(
    NEW.user_id,
    COALESCE(NEW.metric_date, CURRENT_DATE)
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ═══════════════════════════════════════════════════════
-- 4. trg_timer_sync_fn — Timer trigger wrapper
-- ═══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_timer_sync_fn()
RETURNS TRIGGER AS $$
BEGIN
  PERFORM public.update_user_daily_metrics(
    NEW.user_id,
    COALESCE(NEW.metric_date, CURRENT_DATE)
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMIT;
