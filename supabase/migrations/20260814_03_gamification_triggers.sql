-- ─────────────────────────────────────────────────────
-- Just One+ — Premium Lig & Oyunlaştırma Ekosistemi
-- Migration 3/5: Trigger Fonksiyonları
--
-- Trigger'lar:
--   • trg_effort_on_workout  — workout_sessions INSERT → efor log
--   • trg_effort_on_timer    — timer_sessions INSERT → efor log
--   • trg_water_reward       — su hedefi karşılanınca → bonus puan
--   • trg_measurement_reward — ölçüm girişinde → bonus puan
--   • trg_streak_reward      — seri güncelleme → bonus puan
--   • check_and_award_badges — rozet motoru master trigger
--   • check_time_badges      — zaman bazlı rozetler
--   • check_milestone_badges — milestone rozetleri
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- 1. TRIGGER: workout_sessions INSERT → Efor Logu
--
-- Mevcut trg_workout_sync_fn ile çakışmaz — ayrı trigger.
-- is_valid_for_streak = TRUE koşulu korunur.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_effort_on_workout()
RETURNS TRIGGER AS $$
DECLARE
  v_effort      NUMERIC;
  v_multiplier  NUMERIC := 1.0;
  v_config      RECORD;
  v_weight_kg   NUMERIC;
  v_quota       JSONB;
BEGIN
  -- Sadece geçerli antrenmanlar puan kazanır
  IF NOT COALESCE(NEW.is_valid_for_streak, FALSE) THEN
    RETURN NEW;
  END IF;

  -- Kota kontrolü (cooldown + günlük limit)
  v_quota := public.check_and_update_quota(NEW.user_id, 'workout');
  IF NOT (v_quota->>'allowed')::BOOLEAN THEN
    -- Kota aşıldı — efor logu yazma ama antrenmanı kaydet
    RAISE LOG '[Effort] Kota aşıldı (workout) — user_id=%, sebep=%',
      NEW.user_id, v_quota->>'reason';
    RETURN NEW;
  END IF;

  -- Kullanıcı kilosunu al (kalori normalizasyonu için)
  SELECT COALESCE(us.weight_kg, 70.0)
  INTO v_weight_kg
  FROM public.user_stats us
  WHERE us.user_id = NEW.user_id;

  IF v_weight_kg IS NULL THEN v_weight_kg := 70.0; END IF;

  -- Effort config lookup (exercises_data'dan ilk egzersizin bilgisi)
  -- Basitleştirilmiş: workout düzeyinde ortalama multiplier
  -- İleride egzersiz bazlı detay eklenebilir
  SELECT COALESCE(ec.effort_multiplier, 1.0)
  INTO v_multiplier
  FROM public.exercise_effort_config ec
  WHERE ec.match_type = 'default'
  LIMIT 1;

  IF v_multiplier IS NULL THEN v_multiplier := 1.0; END IF;

  -- Efor puanı hesapla
  v_effort := public.calculate_effort_points(
    p_source_type        := 'workout',
    p_duration_seconds   := COALESCE(NEW.total_duration_seconds, 0),
    p_estimated_calories := COALESCE(NEW.estimated_calories, 0),
    p_total_volume_kg    := COALESCE(NEW.total_volume_kg, 0),
    p_exercise_count     := COALESCE(NEW.completed_exercise_count, 0),
    p_effort_multiplier  := v_multiplier,
    p_user_weight_kg     := v_weight_kg
  );

  -- Efor logu kaydet + weekly score güncelle
  PERFORM public.upsert_effort_log(
    p_user_id      := NEW.user_id,
    p_source_type  := 'workout',
    p_source_id    := NEW.id,
    p_effort_value := v_effort,
    p_raw_data     := jsonb_build_object(
      'duration_s', NEW.total_duration_seconds,
      'calories', NEW.estimated_calories,
      'volume_kg', NEW.total_volume_kg,
      'exercise_count', NEW.completed_exercise_count,
      'multiplier', v_multiplier,
      'user_weight', v_weight_kg
    )
  );

  -- Rozet kontrolü (async-safe)
  PERFORM public.check_and_award_badges(NEW.user_id, 'workout', NEW.id);

  RAISE LOG '[Effort] Workout efor logu: user=%, effort=%, workout=%',
    NEW.user_id, v_effort, NEW.id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

-- Trigger oluştur (mevcut trigger'larla birlikte çalışır)
DROP TRIGGER IF EXISTS trg_effort_on_workout ON public.workout_sessions;
CREATE TRIGGER trg_effort_on_workout
  AFTER INSERT ON public.workout_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_effort_on_workout();


-- ══════════════════════════════════════════════════════
-- 2. TRIGGER: timer_sessions INSERT → Efor Logu
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_effort_on_timer()
RETURNS TRIGGER AS $$
DECLARE
  v_effort      NUMERIC;
  v_weight_kg   NUMERIC;
  v_quota       JSONB;
  v_duration    INT;
BEGIN
  v_duration := COALESCE(NEW.total_duration_seconds, 0);

  -- Min 10 dk (600s) — workout ile aynı anti-cheat kuralı
  IF v_duration < 600 THEN
    RETURN NEW;
  END IF;

  -- Kota kontrolü
  v_quota := public.check_and_update_quota(NEW.user_id, 'timer');
  IF NOT (v_quota->>'allowed')::BOOLEAN THEN
    RAISE LOG '[Effort] Kota aşıldı (timer) — user_id=%, sebep=%',
      NEW.user_id, v_quota->>'reason';
    RETURN NEW;
  END IF;

  -- Kullanıcı kilosu
  SELECT COALESCE(us.weight_kg, 70.0)
  INTO v_weight_kg
  FROM public.user_stats us
  WHERE us.user_id = NEW.user_id;

  IF v_weight_kg IS NULL THEN v_weight_kg := 70.0; END IF;

  -- Efor puanı hesapla (timer'da volume yok)
  v_effort := public.calculate_effort_points(
    p_source_type        := 'timer',
    p_duration_seconds   := v_duration,
    p_estimated_calories := COALESCE(NEW.estimated_calories, 0),
    p_total_volume_kg    := 0,
    p_exercise_count     := COALESCE(NEW.round_count, 0),
    p_effort_multiplier  := 1.0,
    p_user_weight_kg     := v_weight_kg
  );

  PERFORM public.upsert_effort_log(
    p_user_id      := NEW.user_id,
    p_source_type  := 'timer',
    p_source_id    := NEW.id,
    p_effort_value := v_effort,
    p_raw_data     := jsonb_build_object(
      'duration_s', v_duration,
      'calories', NEW.estimated_calories,
      'rounds', NEW.round_count,
      'module', NEW.module_type,
      'user_weight', v_weight_kg
    )
  );

  PERFORM public.check_and_award_badges(NEW.user_id, 'timer', NEW.id);

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

DROP TRIGGER IF EXISTS trg_effort_on_timer ON public.timer_sessions;
CREATE TRIGGER trg_effort_on_timer
  AFTER INSERT ON public.timer_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_effort_on_timer();


-- ══════════════════════════════════════════════════════
-- 3. TRIGGER: Su hedefi karşılanınca → bonus puan
--
-- Mevcut sync_water_to_daily_metrics trigger'ı yanında
-- çalışır. Günlük su hedefine ulaşıldığında +10 puan.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_water_effort_check()
RETURNS TRIGGER AS $$
DECLARE
  v_today         DATE;
  v_total_ml      INT;
  v_target_ml     INT;
  v_quota         JSONB;
BEGIN
  v_today := (now() AT TIME ZONE 'Europe/Istanbul')::DATE;

  -- Bugünkü toplam su tüketimini hesapla
  SELECT COALESCE(SUM(amount_ml), 0)::INT
  INTO v_total_ml
  FROM public.water_consumption_logs
  WHERE user_id = NEW.user_id
    AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today;

  -- Hedefi al
  SELECT COALESCE(water_target_ml, 3000)
  INTO v_target_ml
  FROM public.user_stats
  WHERE user_id = NEW.user_id;

  IF v_target_ml IS NULL THEN v_target_ml := 3000; END IF;

  -- Hedefe ulaştı mı?
  IF v_total_ml >= v_target_ml THEN
    -- Kota kontrolü (günde max 1 su puanı)
    v_quota := public.check_and_update_quota(NEW.user_id, 'water_reward');

    IF (v_quota->>'allowed')::BOOLEAN THEN
      -- +10 su bonus puanı
      PERFORM public.upsert_effort_log(
        p_user_id      := NEW.user_id,
        p_source_type  := 'water',
        p_source_id    := NEW.id,
        p_effort_value := public.calculate_effort_points('water'),
        p_raw_data     := jsonb_build_object(
          'total_ml', v_total_ml,
          'target_ml', v_target_ml,
          'date', v_today
        )
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

DROP TRIGGER IF EXISTS trg_water_effort_check ON public.water_consumption_logs;
CREATE TRIGGER trg_water_effort_check
  AFTER INSERT ON public.water_consumption_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_water_effort_check();


-- ══════════════════════════════════════════════════════
-- 4. TRIGGER: Ölçüm girişinde → bonus puan
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_measurement_effort_check()
RETURNS TRIGGER AS $$
DECLARE
  v_quota JSONB;
BEGIN
  -- Kota kontrolü (haftada max 1 ölçüm puanı)
  v_quota := public.check_and_update_quota(NEW.user_id, 'measurement_reward');

  IF (v_quota->>'allowed')::BOOLEAN THEN
    -- +15 ölçüm bonus puanı
    PERFORM public.upsert_effort_log(
      p_user_id      := NEW.user_id,
      p_source_type  := 'measurement',
      p_source_id    := NEW.id,
      p_effort_value := public.calculate_effort_points('measurement'),
      p_raw_data     := jsonb_build_object(
        'weight_kg', NEW.weight_kg,
        'measured_at', NEW.measured_at
      )
    );
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

DROP TRIGGER IF EXISTS trg_measurement_effort_check ON public.user_measurements;
CREATE TRIGGER trg_measurement_effort_check
  AFTER INSERT ON public.user_measurements
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_measurement_effort_check();


-- ══════════════════════════════════════════════════════
-- 5. BADGE ENGINE — Master fonksiyon + Kategori kontrolleri
-- ══════════════════════════════════════════════════════

-- ── 5a. Helper: award_badge (tekrar kontrolü dahil) ──

CREATE OR REPLACE FUNCTION public.award_badge(
  p_user_id  UUID,
  p_badge_id TEXT,
  p_metadata JSONB DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
  v_badge     RECORD;
  v_awarded   BOOLEAN := FALSE;
  v_season_id INT;
BEGIN
  -- Rozet tanımını al
  SELECT * INTO v_badge
  FROM public.badges
  WHERE id = p_badge_id AND is_active = TRUE;

  IF v_badge IS NULL THEN RETURN FALSE; END IF;

  -- Aktif sezonu al
  SELECT id INTO v_season_id FROM public.seasons WHERE is_active = TRUE LIMIT 1;

  -- Tekrarlanabilir rozetler season_id ile ayrılır
  IF v_badge.is_repeatable THEN
    INSERT INTO public.user_badges (user_id, badge_id, week_key, season_id, metadata)
    VALUES (
      p_user_id, p_badge_id,
      public.get_current_week_key(),
      v_season_id,
      p_metadata
    )
    ON CONFLICT (user_id, badge_id, season_id) DO NOTHING;
  ELSE
    INSERT INTO public.user_badges (user_id, badge_id, week_key, season_id, metadata)
    VALUES (
      p_user_id, p_badge_id,
      public.get_current_week_key(),
      v_season_id,
      p_metadata
    )
    ON CONFLICT (user_id, badge_id, season_id) DO NOTHING;
  END IF;

  GET DIAGNOSTICS v_awarded = ROW_COUNT;

  -- Rozet kazanıldıysa bildirim gönder
  IF v_awarded > 0 THEN
    INSERT INTO public.notifications (user_id, title, message, type, action_route)
    VALUES (
      p_user_id,
      '🏅 Yeni Rozet!',
      v_badge.display_name || ' rozetini kazandın! — ' || v_badge.description,
      'achievement',
      '/badges'
    );

    -- Rozet bonus puanı varsa effort log'a ekle
    IF v_badge.points_reward > 0 THEN
      PERFORM public.upsert_effort_log(
        p_user_id      := p_user_id,
        p_source_type  := 'streak', -- bonus puan kategorisi
        p_source_id    := gen_random_uuid(), -- unique ID
        p_effort_value := v_badge.points_reward,
        p_raw_data     := jsonb_build_object('badge_id', p_badge_id, 'bonus', TRUE)
      );
    END IF;
  END IF;

  RETURN v_awarded > 0;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ── 5b. check_time_badges: Erkenci Kuş, Gece Kuşu, Hafta Sonu Savaşçısı ──

CREATE OR REPLACE FUNCTION public.check_time_badges(
  p_user_id    UUID,
  p_completed  TIMESTAMPTZ
)
RETURNS VOID AS $$
DECLARE
  v_hour INT;
  v_dow  INT;
BEGIN
  v_hour := EXTRACT(HOUR FROM p_completed AT TIME ZONE 'Europe/Istanbul');
  v_dow  := EXTRACT(ISODOW FROM p_completed AT TIME ZONE 'Europe/Istanbul');

  -- Erkenci Kuş: 06:00 öncesi antrenman
  IF v_hour < 6 THEN
    PERFORM public.award_badge(p_user_id, 'early_bird');
  END IF;

  -- Gece Kuşu: 22:00 sonrası antrenman
  IF v_hour >= 22 THEN
    PERFORM public.award_badge(p_user_id, 'night_owl');
  END IF;

  -- Hafta Sonu Savaşçısı: Cumartesi (6) veya Pazar (7)
  IF v_dow IN (6, 7) THEN
    -- Her iki günde de antrenman yapmış mı kontrol et
    IF EXISTS (
      SELECT 1 FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND EXTRACT(ISODOW FROM completed_at AT TIME ZONE 'Europe/Istanbul') = 6
        AND (completed_at AT TIME ZONE 'Europe/Istanbul')::DATE
            >= (p_completed AT TIME ZONE 'Europe/Istanbul')::DATE - 6
    ) AND EXISTS (
      SELECT 1 FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND EXTRACT(ISODOW FROM completed_at AT TIME ZONE 'Europe/Istanbul') = 7
        AND (completed_at AT TIME ZONE 'Europe/Istanbul')::DATE
            >= (p_completed AT TIME ZONE 'Europe/Istanbul')::DATE - 6
    ) THEN
      PERFORM public.award_badge(p_user_id, 'weekend_warrior');
    END IF;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ── 5c. check_milestone_badges: Antrenman sayısı, kalori, volüm ──

CREATE OR REPLACE FUNCTION public.check_milestone_badges(
  p_user_id         UUID,
  p_calories        INT DEFAULT 0,
  p_volume_kg       DOUBLE PRECISION DEFAULT 0
)
RETURNS VOID AS $$
DECLARE
  v_total_workouts BIGINT;
BEGIN
  -- Toplam antrenman sayısı (workout + timer)
  SELECT COUNT(*) INTO v_total_workouts
  FROM (
    SELECT id FROM public.workout_sessions
    WHERE user_id = p_user_id AND is_valid_for_streak = TRUE
    UNION ALL
    SELECT id FROM public.timer_sessions
    WHERE user_id = p_user_id AND total_duration_seconds >= 600
  ) combined;

  -- Milestone rozetleri
  IF v_total_workouts >= 1 THEN
    PERFORM public.award_badge(p_user_id, 'first_workout');
  END IF;
  IF v_total_workouts >= 10 THEN
    PERFORM public.award_badge(p_user_id, 'workout_10');
  END IF;
  IF v_total_workouts >= 50 THEN
    PERFORM public.award_badge(p_user_id, 'workout_50');
  END IF;
  IF v_total_workouts >= 100 THEN
    PERFORM public.award_badge(p_user_id, 'workout_100');
  END IF;
  IF v_total_workouts >= 365 THEN
    PERFORM public.award_badge(p_user_id, 'workout_365');
  END IF;

  -- Tek seans kalori rozetleri
  IF p_calories >= 500 THEN
    PERFORM public.award_badge(p_user_id, 'calorie_500');
  END IF;
  IF p_calories >= 1000 THEN
    PERFORM public.award_badge(p_user_id, 'calorie_1000');
  END IF;

  -- Tek seans volüm rozetleri
  IF p_volume_kg >= 1000 THEN
    PERFORM public.award_badge(p_user_id, 'volume_1000');
  END IF;
  IF p_volume_kg >= 10000 THEN
    PERFORM public.award_badge(p_user_id, 'volume_10000');
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ── 5d. check_streak_badges: Seri rozetleri ──

CREATE OR REPLACE FUNCTION public.check_streak_badges(p_user_id UUID)
RETURNS VOID AS $$
DECLARE
  v_streak INT;
BEGIN
  -- Mevcut streak RPC'sini kullan
  SELECT current_streak INTO v_streak
  FROM public.get_user_streak(p_user_id);

  IF v_streak IS NULL THEN RETURN; END IF;

  IF v_streak >= 3 THEN
    PERFORM public.award_badge(p_user_id, 'streak_3');
  END IF;
  IF v_streak >= 7 THEN
    PERFORM public.award_badge(p_user_id, 'streak_7');
  END IF;
  IF v_streak >= 14 THEN
    PERFORM public.award_badge(p_user_id, 'streak_14');
  END IF;
  IF v_streak >= 30 THEN
    PERFORM public.award_badge(p_user_id, 'streak_30');
  END IF;
  IF v_streak >= 100 THEN
    PERFORM public.award_badge(p_user_id, 'streak_100');
  END IF;

  -- Seri bonus puanı (haftalık skora eklenir)
  IF v_streak > 0 THEN
    PERFORM public.upsert_effort_log(
      p_user_id      := p_user_id,
      p_source_type  := 'streak',
      p_source_id    := (p_user_id::TEXT || '-streak-' || public.get_current_week_key())::UUID,
      p_effort_value := public.calculate_effort_points('streak', p_exercise_count := v_streak),
      p_raw_data     := jsonb_build_object('streak_days', v_streak)
    );
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ── 5e. check_and_award_badges: Master fonksiyon ──

CREATE OR REPLACE FUNCTION public.check_and_award_badges(
  p_user_id     UUID,
  p_source_type TEXT,     -- 'workout', 'timer'
  p_source_id   UUID
)
RETURNS VOID AS $$
DECLARE
  v_completed_at TIMESTAMPTZ;
  v_calories     INT := 0;
  v_volume_kg    DOUBLE PRECISION := 0;
BEGIN
  -- Kaynak verisini al
  IF p_source_type = 'workout' THEN
    SELECT completed_at, COALESCE(estimated_calories, 0), COALESCE(total_volume_kg, 0)
    INTO v_completed_at, v_calories, v_volume_kg
    FROM public.workout_sessions
    WHERE id = p_source_id;
  ELSIF p_source_type = 'timer' THEN
    SELECT created_at, COALESCE(estimated_calories, 0), 0
    INTO v_completed_at, v_calories, v_volume_kg
    FROM public.timer_sessions
    WHERE id = p_source_id;
  ELSE
    RETURN;
  END IF;

  IF v_completed_at IS NULL THEN RETURN; END IF;

  -- Kategori bazlı rozet kontrolleri
  PERFORM public.check_time_badges(p_user_id, v_completed_at);
  PERFORM public.check_milestone_badges(p_user_id, v_calories, v_volume_kg);
  PERFORM public.check_streak_badges(p_user_id);

END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 6. Güvenlik: Trigger fonksiyon izinleri
-- ══════════════════════════════════════════════════════

REVOKE EXECUTE ON FUNCTION public.award_badge FROM public, anon;
GRANT EXECUTE ON FUNCTION public.award_badge TO service_role;

REVOKE EXECUTE ON FUNCTION public.check_and_award_badges FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_and_award_badges TO service_role;

REVOKE EXECUTE ON FUNCTION public.check_time_badges FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_time_badges TO service_role;

REVOKE EXECUTE ON FUNCTION public.check_milestone_badges FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_milestone_badges TO service_role;

REVOKE EXECUTE ON FUNCTION public.check_streak_badges FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_streak_badges TO service_role;
