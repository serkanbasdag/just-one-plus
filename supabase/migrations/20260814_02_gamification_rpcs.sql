-- ─────────────────────────────────────────────────────
-- Just One+ — Premium Lig & Oyunlaştırma Ekosistemi
-- Migration 2/5: RPC Fonksiyonları
--
-- Fonksiyonlar:
--   • calculate_effort_points()   — Normalize efor hesaplama
--   • get_effort_config()         — Egzersiz efor katsayısı lookup
--   • check_and_update_quota()    — Anti-cheat kota kontrol
--   • upsert_effort_log()         — Efor logu kaydet + weekly score güncelle
--   • upsert_weekly_score()       — Haftalık skor materialization
--   • get_user_league_status()    — Kullanıcının lig durumu
--   • get_league_cohort_leaderboard() — Cohort sıralaması
--   • get_current_week_key()      — ISO hafta anahtarı helper
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- HELPER: get_current_week_key()
-- ISO 8601 hafta anahtarı: '2026-W33'
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_current_week_key()
RETURNS TEXT AS $$
BEGIN
  RETURN to_char(now() AT TIME ZONE 'Europe/Istanbul', 'IYYY-"W"IW');
END;
$$ LANGUAGE plpgsql IMMUTABLE SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 1. get_effort_config()
-- Egzersiz ID'sine göre efor katsayılarını döner.
-- Öncelik: exercise > equipment > category > default
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_effort_config(
  p_exercise_id   UUID DEFAULT NULL,
  p_equipment_key TEXT DEFAULT NULL,
  p_category      TEXT DEFAULT NULL
)
RETURNS TABLE(
  base_virtual_weight NUMERIC,
  effort_multiplier   NUMERIC
) AS $$
BEGIN
  -- 1. Egzersiz bazlı override
  IF p_exercise_id IS NOT NULL THEN
    RETURN QUERY
    SELECT ec.base_virtual_weight, ec.effort_multiplier
    FROM public.exercise_effort_config ec
    WHERE ec.match_type = 'exercise' AND ec.match_value = p_exercise_id::TEXT
    LIMIT 1;
    IF FOUND THEN RETURN; END IF;
  END IF;

  -- 2. Ekipman bazlı
  IF p_equipment_key IS NOT NULL THEN
    RETURN QUERY
    SELECT ec.base_virtual_weight, ec.effort_multiplier
    FROM public.exercise_effort_config ec
    WHERE ec.match_type = 'equipment' AND ec.match_value = p_equipment_key
    LIMIT 1;
    IF FOUND THEN RETURN; END IF;
  END IF;

  -- 3. Kategori bazlı
  IF p_category IS NOT NULL THEN
    RETURN QUERY
    SELECT ec.base_virtual_weight, ec.effort_multiplier
    FROM public.exercise_effort_config ec
    WHERE ec.match_type = 'category' AND ec.match_value = p_category
    LIMIT 1;
    IF FOUND THEN RETURN; END IF;
  END IF;

  -- 4. Global default
  RETURN QUERY
  SELECT ec.base_virtual_weight, ec.effort_multiplier
  FROM public.exercise_effort_config ec
  WHERE ec.match_type = 'default'
  LIMIT 1;

  -- Tabloda default yoksa hardcoded fallback
  IF NOT FOUND THEN
    RETURN QUERY SELECT 0::NUMERIC, 1.00::NUMERIC;
  END IF;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 2. calculate_effort_points()
-- Normalize Edilmiş Effort Puanı (NEP) hesaplama.
--
-- Antrenman/Timer:
--   50 (baz) + dakika×2 (cap 120) + norm_kalori×0.1
--   + ln(volume+1) × 5 × effort_multiplier
--
-- Su: 10 puan (günde 1)
-- Ölçüm: 15 puan (haftada 1)
-- Seri: gün × 5 (max 35)
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.calculate_effort_points(
  p_source_type        TEXT,
  p_duration_seconds   INT DEFAULT 0,
  p_estimated_calories INT DEFAULT 0,
  p_total_volume_kg    DOUBLE PRECISION DEFAULT 0,
  p_exercise_count     INT DEFAULT 0,
  p_effort_multiplier  NUMERIC DEFAULT 1.0,
  p_user_weight_kg     NUMERIC DEFAULT 70.0
)
RETURNS NUMERIC AS $$
DECLARE
  v_points         NUMERIC := 0;
  v_duration_cap   INT;
  v_cal_normalized NUMERIC;
BEGIN
  CASE p_source_type

    WHEN 'workout', 'timer' THEN
      -- Süre: max 120 dk cap (exploit koruması)
      v_duration_cap := LEAST(p_duration_seconds / 60, 120);

      -- Kalori normalizasyonu: kilo bazlı eşitleme
      v_cal_normalized := CASE
        WHEN p_user_weight_kg > 0
        THEN (p_estimated_calories::NUMERIC / p_user_weight_kg) * 100
        ELSE p_estimated_calories * 1.0
      END;

      -- NEP formülü
      v_points := 50                                                     -- Baz puan (seans tamamlama)
               + (v_duration_cap * 2)                                     -- Süre puanı
               + (v_cal_normalized * 0.1)                                 -- Normalize kalori
               + (ln(GREATEST(p_total_volume_kg, 0) + 1) * 5 * p_effort_multiplier); -- Volüm (logaritmik)

    WHEN 'water' THEN
      -- Günlük su hedefini karşılama
      v_points := 10;

    WHEN 'measurement' THEN
      -- Haftalık ölçüm girişi
      v_points := 15;

    WHEN 'streak' THEN
      -- Seri bonus: gün × 5, max 7 gün = 35 puan
      v_points := LEAST(p_exercise_count * 5, 35);

    ELSE
      v_points := 0;

  END CASE;

  RETURN ROUND(GREATEST(v_points, 0), 2);
END;
$$ LANGUAGE plpgsql IMMUTABLE SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 3. check_and_update_quota()
-- Anti-cheat kota kontrol ve güncelleme.
-- İşlem öncesi çağrılır — izin verilmezse sebep döner.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.check_and_update_quota(
  p_user_id     UUID,
  p_action_type TEXT  -- 'workout', 'timer', 'water_reward', 'measurement_reward'
)
RETURNS JSONB AS $$
DECLARE
  v_quota   RECORD;
  v_today   DATE := (now() AT TIME ZONE 'Europe/Istanbul')::DATE;
  v_result  JSONB := '{"allowed": true}'::JSONB;
BEGIN
  -- Kota kaydı yoksa oluştur (upsert)
  INSERT INTO public.user_quotas (user_id)
  VALUES (p_user_id)
  ON CONFLICT (user_id) DO NOTHING;

  -- Kilitle (concurrent request koruması)
  SELECT * INTO v_quota
  FROM public.user_quotas
  WHERE user_id = p_user_id
  FOR UPDATE;

  CASE p_action_type

    WHEN 'workout', 'timer' THEN
      -- Cooldown: Son antrenmandan en az 10 dk geçmeli
      IF v_quota.last_workout_at IS NOT NULL
         AND (now() - v_quota.last_workout_at) < interval '10 minutes' THEN
        RETURN jsonb_build_object(
          'allowed', false,
          'reason', 'cooldown',
          'remaining_seconds',
            EXTRACT(EPOCH FROM (v_quota.last_workout_at + interval '10 minutes' - now()))::INT
        );
      END IF;

      -- Günlük limit: Max 5 antrenman/gün
      IF v_quota.workouts_today_date = v_today
         AND v_quota.workouts_today_count >= 5 THEN
        RETURN jsonb_build_object(
          'allowed', false,
          'reason', 'daily_limit',
          'max', 5
        );
      END IF;

      -- Kotayı güncelle
      UPDATE public.user_quotas SET
        last_workout_at = now(),
        workouts_today_count = CASE
          WHEN workouts_today_date = v_today THEN workouts_today_count + 1
          ELSE 1
        END,
        workouts_today_date = v_today,
        last_effort_at = now(),
        consecutive_idle_days = 0
      WHERE user_id = p_user_id;

    WHEN 'water_reward' THEN
      -- Günde max 1 su puanı
      IF v_quota.last_water_reward_date = v_today THEN
        RETURN jsonb_build_object(
          'allowed', false,
          'reason', 'already_rewarded_today'
        );
      END IF;

      UPDATE public.user_quotas SET
        last_water_reward_date = v_today,
        last_effort_at = now(),
        consecutive_idle_days = 0
      WHERE user_id = p_user_id;

    WHEN 'measurement_reward' THEN
      -- Haftada max 1 ölçüm puanı
      IF v_quota.last_measurement_reward_date IS NOT NULL
         AND (v_today - v_quota.last_measurement_reward_date) < 7 THEN
        RETURN jsonb_build_object(
          'allowed', false,
          'reason', 'weekly_limit',
          'next_available', (v_quota.last_measurement_reward_date + 7)::TEXT
        );
      END IF;

      UPDATE public.user_quotas SET
        last_measurement_reward_date = v_today,
        last_effort_at = now(),
        consecutive_idle_days = 0
      WHERE user_id = p_user_id;

  END CASE;

  RETURN v_result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 4. upsert_effort_log()
-- Efor logu kaydeder ve weekly_scores'u günceller.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.upsert_effort_log(
  p_user_id       UUID,
  p_source_type   TEXT,
  p_source_id     UUID,
  p_effort_value  NUMERIC,
  p_raw_data      JSONB DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
  v_week_key  TEXT;
  v_log_id    UUID;
  v_old_value NUMERIC := 0;
BEGIN
  v_week_key := public.get_current_week_key();

  -- Önceki değeri al (güncelleme durumu için)
  SELECT effort_value INTO v_old_value
  FROM public.effort_logs
  WHERE user_id = p_user_id
    AND source_type = p_source_type
    AND source_id = p_source_id;

  -- Efor logu upsert
  INSERT INTO public.effort_logs (user_id, source_type, source_id, effort_value, raw_data, week_key)
  VALUES (p_user_id, p_source_type, p_source_id, p_effort_value, p_raw_data, v_week_key)
  ON CONFLICT (user_id, source_type, source_id) DO UPDATE SET
    effort_value = EXCLUDED.effort_value,
    raw_data = EXCLUDED.raw_data
  RETURNING id INTO v_log_id;

  -- Weekly score güncelle (delta bazlı)
  INSERT INTO public.weekly_scores (user_id, week_key, total_score, breakdown, last_activity)
  VALUES (
    p_user_id,
    v_week_key,
    p_effort_value,
    jsonb_build_object(p_source_type, p_effort_value),
    now()
  )
  ON CONFLICT (user_id, week_key) DO UPDATE SET
    total_score = public.weekly_scores.total_score - COALESCE(v_old_value, 0) + p_effort_value,
    breakdown = jsonb_set(
      public.weekly_scores.breakdown,
      ARRAY[p_source_type],
      to_jsonb(
        COALESCE((public.weekly_scores.breakdown->>p_source_type)::NUMERIC, 0)
        - COALESCE(v_old_value, 0)
        + p_effort_value
      )
    ),
    last_activity = now(),
    updated_at = now();

  RETURN v_log_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 5. get_user_league_status()
-- Kullanıcının mevcut lig durumunu, cohort bilgisini
-- ve haftalık performansını döner.
-- ══════════════════════════════════════════════════════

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
  v_result       JSONB;
BEGIN
  v_week_key := public.get_current_week_key();

  -- Profil bilgisi
  SELECT league_status, placement_start_date
  INTO v_profile
  FROM public.profiles
  WHERE id = p_user_id;

  -- Placement durumunda ise
  IF v_profile.league_status = 'placement' THEN
    -- Placement puanını da göster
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


-- ══════════════════════════════════════════════════════
-- 6. get_league_cohort_leaderboard()
-- Bir cohort'un sıralamasını döner.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_league_cohort_leaderboard(
  p_user_id  UUID,
  p_week_key TEXT DEFAULT NULL
)
RETURNS TABLE(
  user_id       UUID,
  full_name     TEXT,
  is_masked     BOOLEAN,
  score         NUMERIC,
  rank          BIGINT,
  breakdown     JSONB,
  is_current    BOOLEAN
) AS $$
DECLARE
  v_week_key  TEXT;
  v_cohort_id UUID;
BEGIN
  v_week_key := COALESCE(p_week_key, public.get_current_week_key());

  -- Kullanıcının cohort'unu bul
  SELECT lm.cohort_id INTO v_cohort_id
  FROM public.league_memberships lm
  WHERE lm.user_id = p_user_id AND lm.week_key = v_week_key;

  IF v_cohort_id IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    lm.user_id,
    CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
    COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
    COALESCE(ws.total_score, 0)::NUMERIC AS score,
    ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC) AS rank,
    COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
    (lm.user_id = p_user_id) AS is_current
  FROM public.league_memberships lm
  JOIN public.profiles p ON p.id = lm.user_id
  LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
  WHERE lm.cohort_id = v_cohort_id
  ORDER BY score DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 7. apply_decay_penalty()
-- Puan Erimesi — 7+ gün inaktif kullanıcılara %2 ceza.
-- Günlük cron job tarafından çağrılır.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.apply_decay_penalties()
RETURNS INT AS $$
DECLARE
  v_week_key    TEXT;
  v_affected    INT := 0;
  v_user        RECORD;
  v_decay_amount NUMERIC;
BEGIN
  v_week_key := public.get_current_week_key();

  -- 7+ gün inaktif olan kullanıcıları bul
  FOR v_user IN
    SELECT
      uq.user_id,
      uq.consecutive_idle_days,
      COALESCE(ws.total_score, 0) AS current_score
    FROM public.user_quotas uq
    LEFT JOIN public.weekly_scores ws ON ws.user_id = uq.user_id AND ws.week_key = v_week_key
    WHERE uq.consecutive_idle_days >= 7
      AND COALESCE(ws.total_score, 0) > 0
      -- Sadece aktif lig üyelerine uygula
      AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = uq.user_id AND p.league_status = 'active'
      )
  LOOP
    -- %2 ceza (minimum 1 puan)
    v_decay_amount := GREATEST(v_user.current_score * 0.02, 1);

    -- Weekly score'dan düş
    UPDATE public.weekly_scores SET
      total_score = GREATEST(total_score - v_decay_amount, 0),
      decay_applied = decay_applied + v_decay_amount,
      breakdown = jsonb_set(
        breakdown,
        '{decay}',
        to_jsonb(COALESCE((breakdown->>'decay')::NUMERIC, 0) + v_decay_amount)
      ),
      updated_at = now()
    WHERE user_id = v_user.user_id AND week_key = v_week_key;

    -- "Ligdeki yerini kaybediyorsun" bildirimi gönder (günde max 1)
    INSERT INTO public.notifications (user_id, title, message, type, action_route)
    VALUES (
      v_user.user_id,
      '⚠️ Puan Erimesi',
      'Son 7 gündür antrenman yapmadın. Puanından günlük %2 erimeye başladı. Bir antrenman yap ve erimeyi durdur!',
      'system',
      '/league'
    )
    ON CONFLICT DO NOTHING; -- Aynı gün tekrar bildirim gönderme

    v_affected := v_affected + 1;
  END LOOP;

  RAISE LOG '[Decay] % kullanıcıya puan erimesi uygulandı (hafta: %)', v_affected, v_week_key;
  RETURN v_affected;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 8. increment_idle_days()
-- Her gece çalışır — antrenman yapmayan kullanıcıların
-- consecutive_idle_days sayacını artırır.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.increment_idle_days()
RETURNS VOID AS $$
BEGIN
  UPDATE public.user_quotas
  SET
    consecutive_idle_days = consecutive_idle_days + 1,
    updated_at = now()
  WHERE last_effort_at IS NOT NULL
    AND (now() - last_effort_at) > interval '24 hours';

  -- Yeni kullanıcılar (hiç efor logu yok) sayılmasın
  -- last_effort_at NULL olanlar zaten 0'da kalır
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 9. Güvenlik: Fonksiyon izinleri
-- ══════════════════════════════════════════════════════

REVOKE EXECUTE ON FUNCTION public.calculate_effort_points FROM public, anon;
GRANT EXECUTE ON FUNCTION public.calculate_effort_points TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.check_and_update_quota FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_and_update_quota TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.upsert_effort_log FROM public, anon;
GRANT EXECUTE ON FUNCTION public.upsert_effort_log TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_user_league_status FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_user_league_status TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_league_cohort_leaderboard FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_league_cohort_leaderboard TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_effort_config FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_effort_config TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.apply_decay_penalties FROM public, anon;
GRANT EXECUTE ON FUNCTION public.apply_decay_penalties TO service_role;

REVOKE EXECUTE ON FUNCTION public.increment_idle_days FROM public, anon;
GRANT EXECUTE ON FUNCTION public.increment_idle_days TO service_role;

REVOKE EXECUTE ON FUNCTION public.get_current_week_key FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_current_week_key TO authenticated, service_role;
