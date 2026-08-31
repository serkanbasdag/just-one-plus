--
-- PostgreSQL database dump
--

\restrict jd3r3afSc38Cs7LcT16jJabSOFM8Thcvp1qKaE2uZ8eX9sK9Xygk15YbXeASGNm

-- Dumped from database version 17.6
-- Dumped by pg_dump version 18.6 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA public;


--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA public IS 'standard public schema';


--
-- Name: apply_decay_penalties(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.apply_decay_penalties() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: award_badge(uuid, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.award_badge(p_user_id uuid, p_badge_id text, p_metadata jsonb DEFAULT NULL::jsonb) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_badge         RECORD;
  v_rows_affected INT := 0;    -- FIX: BOOLEAN → INT (ROW_COUNT integer döner)
  v_season_id     INT;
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

  GET DIAGNOSTICS v_rows_affected = ROW_COUNT;   -- FIX: INT = INT (tip uyumlu)

  -- Rozet kazanıldıysa bildirim gönder
  IF v_rows_affected > 0 THEN                    -- FIX: INT > INT (sorunsuz)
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

  RETURN v_rows_affected > 0;                    -- FIX: INT > INT → BOOLEAN (sorunsuz)
END;
$$;


--
-- Name: award_profile_badge(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.award_profile_badge(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_profile_complete BOOLEAN := FALSE;
  v_badge_rec        RECORD;
  v_any_awarded      BOOLEAN := FALSE;
BEGIN
  -- Güvenlik: Sadece kendi rozetini tetikleyebilir
  IF p_user_id IS NULL OR p_user_id != auth.uid() THEN
    RAISE EXCEPTION 'Yetkisiz erişim: Sadece kendi rozet kontrolünüzü tetikleyebilirsiniz.';
  END IF;

  -- Profil tamamlanma kontrolü:
  -- profiles: first_name, last_name, date_of_birth, gender → NOT NULL ve boş değil
  -- user_stats: height_cm, weight_kg → NOT NULL ve > 0
  SELECT
    (p.first_name IS NOT NULL AND TRIM(p.first_name) != '') AND
    (p.last_name  IS NOT NULL AND TRIM(p.last_name)  != '') AND
    (p.date_of_birth IS NOT NULL) AND
    (p.gender IS NOT NULL) AND
    (us.height_cm IS NOT NULL AND us.height_cm > 0) AND
    (us.weight_kg IS NOT NULL AND us.weight_kg > 0)
  INTO v_profile_complete
  FROM public.profiles p
  LEFT JOIN public.user_stats us ON us.user_id = p.id
  WHERE p.id = p_user_id;

  -- Profil eksikse rozet verme
  IF NOT COALESCE(v_profile_complete, FALSE) THEN
    RETURN FALSE;
  END IF;

  -- condition_type = 'profile_complete' olan tüm aktif rozetleri kontrol et
  FOR v_badge_rec IN
    SELECT id FROM public.badges
    WHERE condition_type = 'profile_complete' AND is_active = TRUE
  LOOP
    IF public.award_badge(p_user_id, v_badge_rec.id) THEN
      v_any_awarded := TRUE;
    END IF;
  END LOOP;

  RETURN v_any_awarded;
END;
$$;


--
-- Name: award_share_badge(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.award_share_badge(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_badge_rec   RECORD;
  v_any_awarded BOOLEAN := FALSE;
BEGIN
  -- Güvenlik: Sadece kendi rozetini tetikleyebilir
  IF p_user_id IS NULL OR p_user_id != auth.uid() THEN
    RAISE EXCEPTION 'Yetkisiz erişim: Sadece kendi rozet kontrolünüzü tetikleyebilirsiniz.';
  END IF;

  FOR v_badge_rec IN
    SELECT id FROM public.badges
    WHERE condition_type = 'share_content' AND is_active = TRUE
  LOOP
    IF public.award_badge(p_user_id, v_badge_rec.id) THEN
      v_any_awarded := TRUE;
    END IF;
  END LOOP;

  RETURN v_any_awarded;
END;
$$;


--
-- Name: broadcast_notification(text, text, text, text, text, uuid, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.broadcast_notification(p_title text, p_message text, p_type text DEFAULT 'system'::text, p_action_route text DEFAULT NULL::text, p_target_audience text DEFAULT 'all'::text, p_specific_user_id uuid DEFAULT NULL::uuid, p_scheduled_at timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_batch_id      uuid;
  v_count         int;
  v_guest_count   int := 0;
  v_status        text;
  v_is_future     boolean;
  v_guest_tokens  jsonb := '[]'::jsonb;
BEGIN
  -- ── Parametre doğrulama ──
  IF p_type NOT IN ('system','workout','achievement','content','social','reminder') THEN
    RAISE EXCEPTION 'Geçersiz bildirim türü: %', p_type;
  END IF;

  IF p_target_audience NOT IN (
    'all','active','digital','club','specific','birthday','inactive_7d',
    'event_participants','all_devices','guests_only'
  ) THEN
    RAISE EXCEPTION 'Geçersiz hedef kitle: %', p_target_audience;
  END IF;

  IF p_target_audience = 'specific' AND p_specific_user_id IS NULL THEN
    RAISE EXCEPTION 'Tekil kullanıcı hedefi için user_id zorunludur.';
  END IF;

  -- ── İleri tarih kontrolü ──
  v_is_future := (p_scheduled_at IS NOT NULL AND p_scheduled_at > now());

  IF v_is_future THEN
    v_status := 'pending';
  ELSE
    v_status := 'sent';
  END IF;

  -- ── 1. Batch kaydı oluştur ──
  INSERT INTO notification_batches (
    title, message, type, action_route,
    target_audience, specific_user_id, scheduled_at, status
  )
  VALUES (
    p_title, p_message, p_type, p_action_route,
    p_target_audience, p_specific_user_id, p_scheduled_at, v_status
  )
  RETURNING id INTO v_batch_id;

  -- ── 2. İleri tarihli ise insert yapma ──
  IF v_is_future THEN
    RETURN jsonb_build_object(
      'batch_id', v_batch_id,
      'recipients', 0,
      'scheduled', true,
      'guest_tokens', '[]'::jsonb
    );
  END IF;

  -- ══════════════════════════════════════════════════════════════════════
  -- 3. Hedef kitleye göre gönderim
  -- ══════════════════════════════════════════════════════════════════════

  IF p_target_audience = 'guests_only' THEN
    -- ── Sadece ziyaretçiler: notifications tablosuna INSERT yok ──
    -- ── Ziyaretçi token'larını JSON olarak döndür ──
    SELECT jsonb_agg(jsonb_build_object('token', dt.token, 'platform', dt.platform))
    INTO v_guest_tokens
    FROM device_tokens dt
    WHERE dt.user_id IS NULL;

    v_guest_tokens := COALESCE(v_guest_tokens, '[]'::jsonb);
    v_guest_count := jsonb_array_length(v_guest_tokens);
    v_count := 0;

  ELSIF p_target_audience = 'all_devices' THEN
    -- ── Tüm cihazlar: üyeler için notifications INSERT + ziyaretçi token'ları döndür ──

    -- 3a. Üyeler için mevcut akış (profiles → notifications INSERT)
    INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
    SELECT p.id, p_title, p_message, p_type, p_action_route, v_batch_id
    FROM profiles p;

    GET DIAGNOSTICS v_count = ROW_COUNT;

    -- 3b. Ziyaretçi token'larını JSON olarak döndür (üye olmayanlar)
    SELECT jsonb_agg(jsonb_build_object('token', dt.token, 'platform', dt.platform))
    INTO v_guest_tokens
    FROM device_tokens dt
    WHERE dt.user_id IS NULL;

    v_guest_tokens := COALESCE(v_guest_tokens, '[]'::jsonb);
    v_guest_count := jsonb_array_length(v_guest_tokens);

  ELSE
    -- ── Mevcut hedef kitleler: eski akış aynen devam ──
    INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
    SELECT p.id, p_title, p_message, p_type, p_action_route, v_batch_id
    FROM profiles p
    WHERE
      CASE p_target_audience
        WHEN 'all'                THEN true
        WHEN 'active'             THEN p.is_active = true
        WHEN 'digital'            THEN p.is_active = true AND p.membership_type = 'digital'
        WHEN 'club'               THEN p.is_active = true AND p.membership_type = 'club'
        WHEN 'birthday'           THEN
          p.is_active = true
          AND p.date_of_birth IS NOT NULL
          AND EXTRACT(MONTH FROM p.date_of_birth) = EXTRACT(MONTH FROM CURRENT_DATE)
          AND EXTRACT(DAY   FROM p.date_of_birth) = EXTRACT(DAY   FROM CURRENT_DATE)
        WHEN 'inactive_7d'        THEN
          p.is_active = true
          AND (p.last_active_at IS NULL OR p.last_active_at < NOW() - INTERVAL '7 days')
        WHEN 'specific'           THEN p.id = p_specific_user_id
        WHEN 'event_participants' THEN true
      END;

    GET DIAGNOSTICS v_count = ROW_COUNT;
  END IF;

  -- ── 4. Batch'e toplam alıcı sayısını yaz (üye + ziyaretçi) ──
  UPDATE notification_batches
  SET total_recipients = v_count + v_guest_count
  WHERE id = v_batch_id;

  RETURN jsonb_build_object(
    'batch_id',      v_batch_id,
    'recipients',    v_count + v_guest_count,
    'scheduled',     false,
    'guest_tokens',  v_guest_tokens
  );
END;
$$;


--
-- Name: calculate_effort_points(text, integer, integer, double precision, integer, numeric, numeric); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.calculate_effort_points(p_source_type text, p_duration_seconds integer DEFAULT 0, p_estimated_calories integer DEFAULT 0, p_total_volume_kg double precision DEFAULT 0, p_exercise_count integer DEFAULT 0, p_effort_multiplier numeric DEFAULT 1.0, p_user_weight_kg numeric DEFAULT 70.0) RETURNS numeric
    LANGUAGE plpgsql IMMUTABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: check_and_award_badges(uuid, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_and_award_badges(p_user_id uuid, p_source_type text, p_source_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_completed_at      TIMESTAMPTZ;
  v_calories          INT := 0;
  v_volume_kg         DOUBLE PRECISION := 0;
  -- Yeni kural değişkenleri
  v_dow               INT;
  v_month             INT;
  v_day_of_month      INT;
  v_prev_workout_at   TIMESTAMPTZ;
  v_gap_days          INT;
  v_night_count       BIGINT;
  v_after_hour        INT;
  v_required_count    INT;
  v_week_start        TIMESTAMPTZ;
  v_badge_rec         RECORD;
BEGIN
  -- ── Kaynak verisini al ──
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

  -- ── Mevcut kategori bazlı rozet kontrolleri ──
  PERFORM public.check_time_badges(p_user_id, v_completed_at);
  PERFORM public.check_milestone_badges(p_user_id, v_calories, v_volume_kg);
  PERFORM public.check_streak_badges(p_user_id);

  -- ══════════════════════════════════════════════════════
  -- YENİ DİNAMİK KURALLAR
  -- ══════════════════════════════════════════════════════

  -- ── day_of_week: Haftanın günü bazlı rozetler ──
  -- ISODOW: 1=Pazartesi, 2=Salı, ... 7=Pazar
  v_dow := EXTRACT(ISODOW FROM v_completed_at AT TIME ZONE 'Europe/Istanbul')::INT;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'day_of_week' AND is_active = TRUE
  LOOP
    IF v_dow = (v_badge_rec.condition_value->>'day')::INT THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id);
    END IF;
  END LOOP;

  -- ── exact_date: Belirli tarih bazlı rozetler (ay + gün) ──
  -- Örn: Yılbaşı antrenmanı {"month": 1, "day": 1}
  v_month        := EXTRACT(MONTH FROM v_completed_at AT TIME ZONE 'Europe/Istanbul')::INT;
  v_day_of_month := EXTRACT(DAY   FROM v_completed_at AT TIME ZONE 'Europe/Istanbul')::INT;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'exact_date' AND is_active = TRUE
  LOOP
    IF v_month = (v_badge_rec.condition_value->>'month')::INT
       AND v_day_of_month = (v_badge_rec.condition_value->>'day')::INT THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id);
    END IF;
  END LOOP;

  -- ── comeback_days: Uzun aradan sonra geri dönüş ──
  -- Son antrenman ile bu antrenman arasındaki gün farkı
  SELECT MAX(session_time) INTO v_prev_workout_at FROM (
    SELECT completed_at AS session_time
    FROM public.workout_sessions
    WHERE user_id = p_user_id AND id != p_source_id AND is_valid_for_streak = TRUE
    UNION ALL
    SELECT created_at AS session_time
    FROM public.timer_sessions
    WHERE user_id = p_user_id AND id != p_source_id AND total_duration_seconds >= 600
  ) prev_sessions
  WHERE session_time < v_completed_at;

  IF v_prev_workout_at IS NOT NULL THEN
    v_gap_days := EXTRACT(EPOCH FROM (v_completed_at - v_prev_workout_at))::INT / 86400;

    FOR v_badge_rec IN
      SELECT id, condition_value FROM public.badges
      WHERE condition_type = 'comeback_days' AND is_active = TRUE
    LOOP
      IF v_gap_days >= (v_badge_rec.condition_value->>'days')::INT THEN
        PERFORM public.award_badge(p_user_id, v_badge_rec.id,
          jsonb_build_object('gap_days', v_gap_days));
      END IF;
    END LOOP;
  END IF;

  -- ── night_workouts_week: Bu hafta gece antrenman sayısı ──
  -- Örn: {"count": 3, "after_hour": 23}
  v_week_start := date_trunc('week', v_completed_at AT TIME ZONE 'Europe/Istanbul');

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'night_workouts_week' AND is_active = TRUE
  LOOP
    v_after_hour     := COALESCE((v_badge_rec.condition_value->>'after_hour')::INT, 23);
    v_required_count := COALESCE((v_badge_rec.condition_value->>'count')::INT, 3);

    SELECT COUNT(*) INTO v_night_count FROM (
      SELECT id FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND is_valid_for_streak = TRUE
        AND EXTRACT(HOUR FROM completed_at AT TIME ZONE 'Europe/Istanbul') >= v_after_hour
        AND (completed_at AT TIME ZONE 'Europe/Istanbul') >= v_week_start
      UNION ALL
      SELECT id FROM public.timer_sessions
      WHERE user_id = p_user_id
        AND total_duration_seconds >= 600
        AND EXTRACT(HOUR FROM created_at AT TIME ZONE 'Europe/Istanbul') >= v_after_hour
        AND (created_at AT TIME ZONE 'Europe/Istanbul') >= v_week_start
    ) night_sessions;

    IF v_night_count >= v_required_count THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('night_count', v_night_count, 'week_start', v_week_start::TEXT));
    END IF;
  END LOOP;

END;
$$;


--
-- Name: check_and_update_quota(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_and_update_quota(p_user_id uuid, p_action_type text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: check_email_exists(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_email_exists(email_to_check text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  -- Rate limit: 1 dakikada max 30 sorgu
  PERFORM public.check_rpc_rate_limit('check_email_exists', 30, 60);

  RETURN EXISTS (
    SELECT 1 FROM auth.users WHERE email = lower(trim(email_to_check))
  );
END;
$$;


--
-- Name: check_email_verified_status(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_email_verified_status(email_to_check text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _confirmed_at TIMESTAMPTZ;
BEGIN
  -- Rate limit: 1 dakikada max 30 sorgu
  PERFORM public.check_rpc_rate_limit('check_email_verified_status', 30, 60);

  SELECT email_confirmed_at
    INTO _confirmed_at
    FROM auth.users
   WHERE email = lower(trim(email_to_check))
   LIMIT 1;

  IF NOT FOUND THEN
    RETURN 'not_found';
  END IF;

  IF _confirmed_at IS NULL THEN
    RETURN 'unverified';
  END IF;

  RETURN 'verified';
END;
$$;


--
-- Name: check_milestone_badges(uuid, integer, double precision); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_milestone_badges(p_user_id uuid, p_calories integer DEFAULT 0, p_volume_kg double precision DEFAULT 0) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_total_workouts    BIGINT;
  v_lifetime_volume   NUMERIC := 0;
  v_lifetime_calories NUMERIC := 0;
  v_total_events      BIGINT  := 0;
  v_badge_rec         RECORD;
BEGIN
  -- ── Toplam antrenman sayısı (workout + timer) ──
  SELECT COUNT(*) INTO v_total_workouts
  FROM (
    SELECT id FROM public.workout_sessions
    WHERE user_id = p_user_id AND is_valid_for_streak = TRUE
    UNION ALL
    SELECT id FROM public.timer_sessions
    WHERE user_id = p_user_id AND total_duration_seconds >= 600
  ) combined;

  -- ── Mevcut hardcoded milestone rozetleri ──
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

  -- ══════════════════════════════════════════════════════
  -- YENİ DİNAMİK KURALLAR
  -- badges tablosundan condition_type ile taranır.
  -- Yeni rozet eklemek için sadece INSERT INTO badges yeterli.
  -- ══════════════════════════════════════════════════════

  -- ── total_volume: Kullanıcının tüm zamanlar toplam volümü ──
  SELECT COALESCE(SUM(total_volume_kg), 0)
  INTO v_lifetime_volume
  FROM public.workout_sessions
  WHERE user_id = p_user_id AND is_valid_for_streak = TRUE;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'total_volume' AND is_active = TRUE
  LOOP
    IF v_lifetime_volume >= (v_badge_rec.condition_value->>'kg')::NUMERIC THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('lifetime_volume_kg', ROUND(v_lifetime_volume, 1)));
    END IF;
  END LOOP;

  -- ── total_calories: Kullanıcının tüm zamanlar toplam kalorisi ──
  SELECT COALESCE(SUM(estimated_calories), 0)
  INTO v_lifetime_calories
  FROM public.workout_sessions
  WHERE user_id = p_user_id AND is_valid_for_streak = TRUE;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'total_calories' AND is_active = TRUE
  LOOP
    IF v_lifetime_calories >= (v_badge_rec.condition_value->>'kcal')::NUMERIC THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('lifetime_calories', ROUND(v_lifetime_calories, 0)));
    END IF;
  END LOOP;

  -- ── total_events: Kullanıcının toplam katıldığı etkinlik sayısı ──
  SELECT COUNT(*) INTO v_total_events
  FROM public.event_participants
  WHERE user_id = p_user_id;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'total_events' AND is_active = TRUE
  LOOP
    IF v_total_events >= (v_badge_rec.condition_value->>'count')::INT THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('total_events', v_total_events));
    END IF;
  END LOOP;

END;
$$;


--
-- Name: check_rpc_rate_limit(text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_rpc_rate_limit(p_endpoint text, p_max_requests integer DEFAULT 30, p_window_seconds integer DEFAULT 60) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_headers JSON;
  v_ip      TEXT;
  v_count   INT;
BEGIN
  -- service_role istekleri rate limit kontrolünden muaftır
  IF current_user = 'service_role' OR (current_setting('request.jwt.claim.role', true) = 'service_role') THEN
    RETURN TRUE;
  END IF;

  -- İstek başlıklarından istemci IP adresini güvenli şekilde al
  BEGIN
    v_headers := current_setting('request.headers', true)::JSON;
    v_ip := COALESCE(
      v_headers->>'cf-connecting-ip',
      v_headers->>'x-real-ip',
      split_part(v_headers->>'x-forwarded-for', ',', 1),
      'unknown'
    );
  EXCEPTION WHEN OTHERS THEN
    v_ip := 'unknown';
  END;

  -- IP tespit edilemediyse çağrıya izin ver
  IF v_ip = 'unknown' OR v_ip IS NULL THEN
    RETURN TRUE;
  END IF;

  -- 1 saatten eski kayıtları temizle (otomatik garbage collection)
  DELETE FROM public.rpc_rate_limits
  WHERE window_start < (now() - interval '1 hour');

  -- IP sayacını atomik olarak güncelle veya yeni sayaç başlat
  INSERT INTO public.rpc_rate_limits (ip_address, endpoint, window_start, request_count)
  VALUES (v_ip, p_endpoint, now(), 1)
  ON CONFLICT (ip_address, endpoint) DO UPDATE
  SET
    request_count = CASE
      WHEN rpc_rate_limits.window_start < (now() - (p_window_seconds || ' seconds')::interval)
      THEN 1
      ELSE rpc_rate_limits.request_count + 1
    END,
    window_start = CASE
      WHEN rpc_rate_limits.window_start < (now() - (p_window_seconds || ' seconds')::interval)
      THEN now()
      ELSE rpc_rate_limits.window_start
    END
  RETURNING request_count INTO v_count;

  -- Kota aşıldıysa hata fırlat (HTTP 429)
  IF v_count > p_max_requests THEN
    RAISE EXCEPTION 'Too many requests. Please wait a minute before trying again.'
      USING ERRCODE = '42901';
  END IF;

  RETURN TRUE;
END;
$$;


--
-- Name: check_streak_badges(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_streak_badges(p_user_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
      -- FIX: Deterministik UUID — MD5 hash ile geçerli UUID formatı
      -- Aynı kullanıcı + aynı hafta = aynı UUID → idempotent upsert
      p_source_id    := CAST(MD5(p_user_id::TEXT || '-streak-' || public.get_current_week_key()) AS UUID),
      p_effort_value := public.calculate_effort_points('streak', p_exercise_count := v_streak),
      p_raw_data     := jsonb_build_object('streak_days', v_streak)
    );
  END IF;
END;
$$;


--
-- Name: check_time_badges(uuid, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_time_badges(p_user_id uuid, p_completed timestamp with time zone) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: cleanup_old_notifications(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.cleanup_old_notifications() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_deleted_notifications int := 0;
  v_deleted_batches int := 0;
BEGIN
  -- 1. Adım: 30 günden eski bildirim kayıtlarını sil (Child tablo)
  WITH deleted_notifs AS (
    DELETE FROM public.notifications
    WHERE created_at < (now() - interval '30 days')
    RETURNING id
  )
  SELECT count(*) INTO v_deleted_notifications FROM deleted_notifs;

  -- 2. Adım: 6 aydan eski bildirim grubu (batch) kayıtlarını sil (Parent tablo)
  -- ON DELETE CASCADE sayesinde varsa ilişkili alt kayıtlar da güvenle temizlenir
  WITH deleted_b AS (
    DELETE FROM public.notification_batches
    WHERE created_at < (now() - interval '6 months')
    RETURNING id
  )
  SELECT count(*) INTO v_deleted_batches FROM deleted_b;

  RETURN jsonb_build_object(
    'deleted_notifications', v_deleted_notifications,
    'deleted_batches', v_deleted_batches,
    'executed_at', now()
  );
END;
$$;


--
-- Name: delete_own_account(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.delete_own_account() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
DECLARE
  _uid UUID := auth.uid();
BEGIN
  -- Oturum açmamış kullanıcı çağırırsa hata fırlat
  IF _uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  -- auth.users'dan sil — CASCADE ile tüm public tablolar temizlenir
  -- (profiles, user_stats, workout_sessions, timer_sessions,
  --  user_measurements, water_consumption_logs, notifications, vs.)
  DELETE FROM auth.users WHERE id = _uid;
END;
$$;


--
-- Name: FUNCTION delete_own_account(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.delete_own_account() IS 'Kullanıcının kendi hesabını kalıcı olarak silmesini sağlar. SECURITY DEFINER ile auth.users erişimi güvenli şekilde yapılır.';


--
-- Name: estimate_audience_reach(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.estimate_audience_reach(p_target_audience text) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_count int;
BEGIN
  CASE p_target_audience
    -- ── Yeni: device_tokens tablosundan ──
    WHEN 'all_devices' THEN
      SELECT COUNT(DISTINCT token) INTO v_count FROM device_tokens;

    WHEN 'guests_only' THEN
      SELECT COUNT(DISTINCT token) INTO v_count FROM device_tokens WHERE user_id IS NULL;

    -- ── Mevcut: profiles tablosundan ──
    ELSE
      SELECT COUNT(*) INTO v_count
      FROM profiles p
      WHERE
        CASE p_target_audience
          WHEN 'all'         THEN true
          WHEN 'active'      THEN p.is_active = true
          WHEN 'digital'     THEN p.is_active = true AND p.membership_type = 'digital'
          WHEN 'club'        THEN p.is_active = true AND p.membership_type = 'club'
          WHEN 'birthday'    THEN
            p.is_active = true
            AND p.date_of_birth IS NOT NULL
            AND EXTRACT(MONTH FROM p.date_of_birth) = EXTRACT(MONTH FROM CURRENT_DATE)
            AND EXTRACT(DAY   FROM p.date_of_birth) = EXTRACT(DAY   FROM CURRENT_DATE)
          WHEN 'inactive_7d' THEN
            p.is_active = true
            AND (p.last_active_at IS NULL OR p.last_active_at < NOW() - INTERVAL '7 days')
          WHEN 'specific'    THEN false
          ELSE false
        END;
  END CASE;

  RETURN v_count;
END;
$$;


--
-- Name: get_activity_report(uuid, date, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_activity_report(p_user_id uuid, p_date_from date DEFAULT NULL::date, p_date_to date DEFAULT NULL::date) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  v_result JSONB;
  v_from   DATE;
  v_to     DATE;
BEGIN
  v_from := COALESCE(p_date_from, CURRENT_DATE - INTERVAL '7 days');
  v_to   := COALESCE(p_date_to, CURRENT_DATE);
  SELECT jsonb_build_object(
    'total_sessions',        COUNT(*),
    'total_duration_seconds', COALESCE(SUM(total_duration_seconds), 0),
    'total_calories',         COALESCE(SUM(estimated_calories), 0),
    'total_volume_kg',        COALESCE(SUM(total_volume_kg), 0)::numeric(10,1),
    'daily_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object('date', d.day::text, 'sessions', d.cnt, 'calories', d.cal, 'duration_seconds', d.dur)
        ORDER BY d.day
      ), '[]'::jsonb)
      FROM (
        SELECT metric_date AS day, COUNT(*)::int AS cnt,
               COALESCE(SUM(estimated_calories), 0)::int AS cal,
               COALESCE(SUM(total_duration_seconds), 0)::int AS dur
        FROM public.workout_sessions
        WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to
        GROUP BY metric_date
      ) d
    ),
    'dow_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object('dow', dw.dow, 'count', dw.cnt) ORDER BY dw.dow
      ), '[]'::jsonb)
      FROM (
        SELECT EXTRACT(ISODOW FROM completed_at)::int AS dow, COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to
        GROUP BY EXTRACT(ISODOW FROM completed_at)
      ) dw
    ),
    'rpe_breakdown', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object('level', r.rpe_level, 'count', r.cnt)), '[]'::jsonb)
      FROM (
        SELECT COALESCE(rpe_level, 'none') AS rpe_level, COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to
        GROUP BY rpe_level
      ) r
    ),
    'source_breakdown', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object('source', s.source_type, 'count', s.cnt)), '[]'::jsonb)
      FROM (
        SELECT source_type, COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to
        GROUP BY source_type
      ) s
    ),
    'location_breakdown', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object('location', l.loc, 'count', l.cnt)), '[]'::jsonb)
      FROM (
        SELECT COALESCE(location, 'gym') AS loc, COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to
        GROUP BY location
      ) l
    ),
    'prev_total_sessions', (
      SELECT COUNT(*) FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND metric_date BETWEEN (v_from - (v_to - v_from + 1)) AND (v_from - 1)
    ),
    'prev_total_calories', (
      SELECT COALESCE(SUM(estimated_calories), 0) FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND metric_date BETWEEN (v_from - (v_to - v_from + 1)) AND (v_from - 1)
    )
  ) INTO v_result
  FROM public.workout_sessions
  WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to;
  RETURN COALESCE(v_result, '{}'::jsonb);
END;
$$;


--
-- Name: get_batch_recipients(uuid, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_batch_recipients(p_batch_id uuid, p_search text DEFAULT ''::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
DECLARE
  v_total int;
  v_recipients jsonb;
  v_clean_search text;
  v_search_query text;
  v_is_uuid boolean := false;
  v_search_uuid uuid;
BEGIN
  -- ── Güvenlik Kilidi: Sadece aktif oturumu olan kullanıcılar çalıştırabilir ──
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Yetkilendirme hatası: Oturum bulunamadı.';
  END IF;

  v_clean_search := trim(coalesce(p_search, ''));
  v_clean_search := regexp_replace(v_clean_search, '^JOSC-', '', 'i');

  -- 1. Arama filtresi yoksa
  IF v_clean_search = '' THEN
    SELECT count(*)::int INTO v_total
    FROM notifications n
    WHERE n.batch_id = p_batch_id;

    SELECT coalesce(jsonb_agg(r), '[]'::jsonb) INTO v_recipients
    FROM (
      SELECT 
        n.id as notification_id,
        n.user_id,
        n.is_read,
        n.created_at,
        p.first_name,
        p.last_name,
        p.avatar_url,
        p.email
      FROM notifications n
      LEFT JOIN profiles p ON p.id = n.user_id
      WHERE n.batch_id = p_batch_id
      ORDER BY n.created_at DESC
      LIMIT p_limit OFFSET p_offset
    ) r;

    RETURN jsonb_build_object(
      'total', v_total,
      'recipients', v_recipients,
      'page', (p_offset / GREATEST(p_limit, 1)) + 1,
      'limit', p_limit
    );
  END IF;

  -- 2. UUID format kontrolü (Index-friendly direct match)
  IF v_clean_search ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
    BEGIN
      v_search_uuid := v_clean_search::uuid;
      v_is_uuid := true;
    EXCEPTION WHEN OTHERS THEN
      v_is_uuid := false;
    END;
  END IF;

  IF v_is_uuid THEN
    -- UUID araması: Doğrudan B-Tree index kullanan tam eşleşme
    SELECT count(*)::int INTO v_total
    FROM notifications n
    LEFT JOIN profiles p ON p.id = n.user_id
    WHERE n.batch_id = p_batch_id
      AND (n.user_id = v_search_uuid OR p.id = v_search_uuid OR n.id = v_search_uuid);

    SELECT coalesce(jsonb_agg(r), '[]'::jsonb) INTO v_recipients
    FROM (
      SELECT 
        n.id as notification_id,
        n.user_id,
        n.is_read,
        n.created_at,
        p.first_name,
        p.last_name,
        p.avatar_url,
        p.email
      FROM notifications n
      LEFT JOIN profiles p ON p.id = n.user_id
      WHERE n.batch_id = p_batch_id
        AND (n.user_id = v_search_uuid OR p.id = v_search_uuid OR n.id = v_search_uuid)
      ORDER BY n.created_at DESC
      LIMIT p_limit OFFSET p_offset
    ) r;

  ELSE
    -- Metin araması: Yalnızca isim ve soyisim kolonlarında ILIKE (UUID text cast yapılmaz)
    v_search_query := '%' || v_clean_search || '%';

    SELECT count(*)::int INTO v_total
    FROM notifications n
    LEFT JOIN profiles p ON p.id = n.user_id
    WHERE n.batch_id = p_batch_id
      AND (
        p.first_name ILIKE v_search_query
        OR p.last_name ILIKE v_search_query
        OR concat(p.first_name, ' ', p.last_name) ILIKE v_search_query
      );

    SELECT coalesce(jsonb_agg(r), '[]'::jsonb) INTO v_recipients
    FROM (
      SELECT 
        n.id as notification_id,
        n.user_id,
        n.is_read,
        n.created_at,
        p.first_name,
        p.last_name,
        p.avatar_url,
        p.email
      FROM notifications n
      LEFT JOIN profiles p ON p.id = n.user_id
      WHERE n.batch_id = p_batch_id
        AND (
          p.first_name ILIKE v_search_query
          OR p.last_name ILIKE v_search_query
          OR concat(p.first_name, ' ', p.last_name) ILIKE v_search_query
        )
      ORDER BY n.created_at DESC
      LIMIT p_limit OFFSET p_offset
    ) r;
  END IF;

  RETURN jsonb_build_object(
    'total', v_total,
    'recipients', v_recipients,
    'page', (p_offset / GREATEST(p_limit, 1)) + 1,
    'limit', p_limit
  );
END;
$_$;


--
-- Name: get_current_week_key(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_current_week_key() RETURNS text
    LANGUAGE sql STABLE
    AS $$
  SELECT to_char(CURRENT_TIMESTAMP AT TIME ZONE 'Europe/Istanbul', 'IYYY') || '-W' || to_char(CURRENT_TIMESTAMP AT TIME ZONE 'Europe/Istanbul', 'IW');
$$;


--
-- Name: get_effort_config(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_effort_config(p_exercise_id uuid DEFAULT NULL::uuid, p_equipment_key text DEFAULT NULL::text, p_category text DEFAULT NULL::text) RETURNS TABLE(base_virtual_weight numeric, effort_multiplier numeric)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: get_leaderboard(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_leaderboard(p_period text, p_date text DEFAULT NULL::text) RETURNS TABLE(user_id uuid, full_name text, is_masked boolean, score bigint, rank bigint, workout_count bigint, total_minutes bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
      ws.is_valid_for_streak = TRUE
      AND CASE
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
    CASE
      WHEN COALESCE(p.is_privacy_enabled, FALSE) THEN
        LEFT(p.first_name, 1) || '*****'
      ELSE
        CONCAT(p.first_name, ' ', p.last_name)
    END::TEXT                                                   AS full_name,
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
$$;


--
-- Name: get_league_cohort_leaderboard(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_league_cohort_leaderboard(p_user_id uuid, p_week_key text DEFAULT NULL::text) RETURNS TABLE(user_id uuid, full_name text, is_masked boolean, score numeric, rank bigint, breakdown jsonb, is_current boolean)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
  WHERE lm.user_id = p_user_id AND lm.week_key = v_week_key
  ORDER BY lm.joined_at DESC
  LIMIT 1;

  IF v_cohort_id IS NOT NULL THEN
    RETURN QUERY
    WITH unique_cohort_members AS (
      SELECT DISTINCT ON (lm.user_id)
        lm.user_id,
        CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
        COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
        COALESCE(ws.total_score, lm.final_score, 0)::NUMERIC AS score,
        COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
        (lm.user_id = p_user_id) AS is_current,
        lm.joined_at
      FROM public.league_memberships lm
      JOIN public.profiles p ON p.id = lm.user_id
      LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
      WHERE lm.cohort_id = v_cohort_id
      ORDER BY lm.user_id, COALESCE(ws.total_score, lm.final_score, 0) DESC, lm.joined_at DESC
    )
    SELECT
      u.user_id,
      u.full_name,
      u.is_masked,
      u.score,
      ROW_NUMBER() OVER (ORDER BY u.score DESC, u.joined_at ASC) AS rank,
      u.breakdown,
      u.is_current
    FROM unique_cohort_members u
    ORDER BY u.score DESC, u.joined_at ASC;
  ELSIF v_league_id IS NOT NULL THEN
    RETURN QUERY
    WITH unique_league_members AS (
      SELECT DISTINCT ON (lm.user_id)
        lm.user_id,
        CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
        COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
        COALESCE(ws.total_score, lm.final_score, 0)::NUMERIC AS score,
        COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
        (lm.user_id = p_user_id) AS is_current,
        lm.joined_at
      FROM public.league_memberships lm
      JOIN public.profiles p ON p.id = lm.user_id
      LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
      WHERE lm.league_id = v_league_id AND lm.week_key = v_week_key
      ORDER BY lm.user_id, COALESCE(ws.total_score, lm.final_score, 0) DESC, lm.joined_at DESC
    )
    SELECT
      u.user_id,
      u.full_name,
      u.is_masked,
      u.score,
      ROW_NUMBER() OVER (ORDER BY u.score DESC, u.joined_at ASC) AS rank,
      u.breakdown,
      u.is_current
    FROM unique_league_members u
    ORDER BY u.score DESC, u.joined_at ASC;
  END IF;
END;
$$;


--
-- Name: get_league_leaderboard(integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_league_leaderboard(p_league_id integer, p_week_key text DEFAULT NULL::text) RETURNS TABLE(user_id uuid, full_name text, is_masked boolean, score numeric, rank bigint, breakdown jsonb, is_current boolean)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_week_key  TEXT;
  v_user_id   UUID;
  v_cohort_id UUID;
BEGIN
  v_week_key := COALESCE(p_week_key, public.get_current_week_key());
  v_user_id := auth.uid();

  -- Kullanıcının bu haftaki cohort'unu bul (varsa)
  IF v_user_id IS NOT NULL THEN
    SELECT lm.cohort_id INTO v_cohort_id
    FROM public.league_memberships lm
    WHERE lm.user_id = v_user_id AND lm.week_key = v_week_key
    ORDER BY lm.joined_at DESC
    LIMIT 1;
  END IF;

  IF v_cohort_id IS NOT NULL THEN
    -- Kullanıcı bir cohort'a dahilse o cohort'un sıralamasını getir (DISTINCT ON ile çoklanma kalkanı)
    RETURN QUERY
    WITH unique_cohort_members AS (
      SELECT DISTINCT ON (lm.user_id)
        lm.user_id,
        CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
        COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
        COALESCE(ws.total_score, lm.final_score, 0)::NUMERIC AS score,
        COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
        (lm.user_id = v_user_id) AS is_current,
        lm.joined_at
      FROM public.league_memberships lm
      JOIN public.profiles p ON p.id = lm.user_id
      LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
      WHERE lm.cohort_id = v_cohort_id
      ORDER BY lm.user_id, COALESCE(ws.total_score, lm.final_score, 0) DESC, lm.joined_at DESC
    )
    SELECT
      u.user_id,
      u.full_name,
      u.is_masked,
      u.score,
      ROW_NUMBER() OVER (ORDER BY u.score DESC, u.joined_at ASC) AS rank,
      u.breakdown,
      u.is_current
    FROM unique_cohort_members u
    ORDER BY u.score DESC, u.joined_at ASC;
  ELSE
    -- Cohort yoksa lig bazında getir (DISTINCT ON ile çoklanma kalkanı)
    RETURN QUERY
    WITH unique_league_members AS (
      SELECT DISTINCT ON (lm.user_id)
        lm.user_id,
        CONCAT(p.first_name, ' ', p.last_name)::TEXT AS full_name,
        COALESCE(p.is_privacy_enabled, FALSE) AS is_masked,
        COALESCE(ws.total_score, lm.final_score, 0)::NUMERIC AS score,
        COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
        (lm.user_id = v_user_id) AS is_current,
        lm.joined_at
      FROM public.league_memberships lm
      JOIN public.profiles p ON p.id = lm.user_id
      LEFT JOIN public.weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_week_key
      WHERE lm.league_id = p_league_id AND lm.week_key = v_week_key
      ORDER BY lm.user_id, COALESCE(ws.total_score, lm.final_score, 0) DESC, lm.joined_at DESC
    )
    SELECT
      u.user_id,
      u.full_name,
      u.is_masked,
      u.score,
      ROW_NUMBER() OVER (ORDER BY u.score DESC, u.joined_at ASC) AS rank,
      u.breakdown,
      u.is_current
    FROM unique_league_members u
    ORDER BY u.score DESC, u.joined_at ASC;
  END IF;
END;
$$;


--
-- Name: get_muscle_distribution(uuid, date, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_muscle_distribution(p_user_id uuid, p_date_from date DEFAULT NULL::date, p_date_to date DEFAULT NULL::date) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  v_from DATE;
  v_to   DATE;
BEGIN
  v_from := COALESCE(p_date_from, CURRENT_DATE - INTERVAL '30 days');
  v_to   := COALESCE(p_date_to, CURRENT_DATE);
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object('muscle', m.muscle, 'count', m.cnt) ORDER BY m.cnt DESC)
    FROM (
      SELECT unnest(target_muscles) AS muscle, COUNT(*)::int AS cnt
      FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND metric_date BETWEEN v_from AND v_to
        AND target_muscles IS NOT NULL
        AND cardinality(target_muscles) > 0
      GROUP BY unnest(target_muscles)
    ) m
  ), '[]'::jsonb);
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: user_notification_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_notification_preferences (
    user_id uuid NOT NULL,
    in_app_gamification_enabled boolean DEFAULT true NOT NULL,
    push_enabled boolean DEFAULT true NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: get_or_create_notification_preferences(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_or_create_notification_preferences() RETURNS public.user_notification_preferences
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_prefs public.user_notification_preferences;
BEGIN
  SELECT * INTO v_prefs
  FROM public.user_notification_preferences
  WHERE user_id = auth.uid();

  IF NOT FOUND THEN
    INSERT INTO public.user_notification_preferences (user_id)
    VALUES (auth.uid())
    RETURNING * INTO v_prefs;
  END IF;

  RETURN v_prefs;
END;
$$;


--
-- Name: get_performance_history(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_performance_history(p_season_id integer DEFAULT NULL::integer) RETURNS TABLE(week_key text, total_score numeric, breakdown jsonb, league_name text, league_tier integer, final_rank integer, cohort_total integer, was_promoted boolean, was_relegated boolean, season_number integer)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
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


--
-- Name: get_performance_trend(uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_performance_trend(p_user_id uuid DEFAULT auth.uid(), p_season_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 12) RETURNS jsonb
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT public.get_performance_history(p_user_id, p_season_id, p_limit);
$$;


--
-- Name: get_personal_records(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_personal_records(p_user_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'exercise_id',   ranked.ex_id,
        'exercise_name', ranked.ex_name,
        'best_weight',   ranked.w,
        'best_reps',     ranked.r,
        'best_1rm',      ROUND(ranked.estimated_1rm::numeric, 1),
        'recorded_at',   ranked.completed_at,
        'total_entries', ranked.entry_count
      )
      ORDER BY ranked.estimated_1rm DESC
    )
    FROM (
      -- ── Adım 3: Her egzersiz için sadece en iyi 1RM'i al ──
      SELECT
        filtered.*,
        ROW_NUMBER() OVER (
          PARTITION BY filtered.ex_id
          ORDER BY filtered.estimated_1rm DESC, filtered.completed_at DESC
        ) AS rn,
        COUNT(*) OVER (PARTITION BY filtered.ex_id) AS entry_count
      FROM (
        -- ── Adım 2: 1RM hesapla + filtrele ──
        SELECT
          with_names.ex_id,
          with_names.ex_name,
          with_names.w,
          with_names.r,
          with_names.completed_at,
          CASE
            WHEN with_names.r <= 1 THEN with_names.w
            ELSE with_names.w * (1.0 + with_names.r / 30.0)
          END AS estimated_1rm
        FROM (
          -- ── Adım 1: JSONB'yi satırlara aç + egzersiz adını eşle ──
          SELECT
            kv.key AS ex_id,
            -- exercises_data dizisinden egzersiz adını bul
            COALESCE(
              (
                SELECT item -> 'exercise' ->> 'name'
                FROM jsonb_array_elements(ws.exercises_data) AS item
                WHERE item -> 'exercise' ->> 'id' = kv.key
                LIMIT 1
              ),
              kv.key  -- isim bulunamazsa ID'yi kullan
            ) AS ex_name,
            (kv.value ->> 'weight')::double precision AS w,
            (kv.value ->> 'primary_value')::int       AS r,
            (kv.value ->> 'type')::int                AS tp,
            ws.completed_at
          FROM public.workout_sessions ws
          CROSS JOIN LATERAL jsonb_each(ws.exercise_results) AS kv
          WHERE ws.user_id = p_user_id
            AND ws.exercise_results IS NOT NULL
            AND ws.exercise_results != '{}'::jsonb
        ) AS with_names
        -- Sadece reps tipinde (type=0) ve geçerli değerler
        WHERE with_names.tp = 0
          AND with_names.w > 0
          AND with_names.r > 0
      ) AS filtered
    ) AS ranked
    WHERE ranked.rn = 1
  ), '[]'::jsonb);
END;
$$;


--
-- Name: get_personal_records_trend(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_personal_records_trend(p_user_id uuid, p_exercise_id text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'recorded_at',   t.completed_at,
        'weight',        t.w,
        'reps',          t.r,
        'estimated_1rm', ROUND(t.estimated_1rm::numeric, 1)
      )
      ORDER BY t.completed_at ASC
    )
    FROM (
      SELECT
        ws.completed_at,
        (ws.exercise_results -> p_exercise_id ->> 'weight')::double precision AS w,
        (ws.exercise_results -> p_exercise_id ->> 'primary_value')::int       AS r,
        CASE
          WHEN (ws.exercise_results -> p_exercise_id ->> 'primary_value')::int <= 1
            THEN (ws.exercise_results -> p_exercise_id ->> 'weight')::double precision
          ELSE (ws.exercise_results -> p_exercise_id ->> 'weight')::double precision
               * (1.0 + (ws.exercise_results -> p_exercise_id ->> 'primary_value')::int / 30.0)
        END AS estimated_1rm
      FROM public.workout_sessions ws
      WHERE ws.user_id = p_user_id
        -- exercise_results içinde bu key var mı?
        AND ws.exercise_results ? p_exercise_id
        -- Sadece reps tipinde (type=0)
        AND (ws.exercise_results -> p_exercise_id ->> 'type')::int = 0
        -- Geçerli değerler
        AND (ws.exercise_results -> p_exercise_id ->> 'weight')::double precision > 0
        AND (ws.exercise_results -> p_exercise_id ->> 'primary_value')::int > 0
    ) t
  ), '[]'::jsonb);
END;
$$;


--
-- Name: get_profile_stats(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_profile_stats(p_user_id uuid) RETURNS TABLE(total_workouts bigint, total_calories bigint, total_duration_minutes bigint)
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    COUNT(*)::BIGINT                                           AS total_workouts,
    COALESCE(SUM(ws.estimated_calories), 0)::BIGINT            AS total_calories,
    COALESCE(SUM(ws.total_duration_seconds) / 60, 0)::BIGINT   AS total_duration_minutes
  FROM public.workout_sessions ws
  WHERE ws.user_id = p_user_id;
END;
$$;


--
-- Name: get_ranking_trend(uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_ranking_trend(p_user_id uuid, p_months integer DEFAULT 6) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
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


--
-- Name: get_season_champion_badges(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_season_champion_badges(p_user_id uuid DEFAULT auth.uid()) RETURNS TABLE(season_number integer, badge_name text, earned_at timestamp with time zone)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    AS $$
BEGIN
  RETURN QUERY
  SELECT
    s.season_number,
    b.display_name AS badge_name,
    ub.earned_at
  FROM user_badges ub
  JOIN badges b ON b.id = ub.badge_id
  LEFT JOIN seasons s ON s.id = ub.season_id
  WHERE ub.user_id = p_user_id
    AND b.category = 'season'
    AND b.slug = 'sezon_sampiyonu'
  ORDER BY ub.earned_at DESC;
END;
$$;


--
-- Name: get_shared_workout(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_shared_workout(p_workout_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_workout    RECORD;
  v_exercises  JSONB;
  v_creator    RECORD;
BEGIN
  -- ── 0) Authenticated kullanıcı kontrolü ──
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501'; -- insufficient_privilege
  END IF;

  -- ── 1) Önce workouts tablosundan dene (template / admin) ──
  SELECT id, title, description, thumbnail_url, duration_minutes,
         level, category, goal, target_muscle_group
    INTO v_workout
    FROM public.workouts
   WHERE id = p_workout_id;

  IF v_workout.id IS NOT NULL THEN
    -- Template antrenman bulundu → egzersizleri workout_exercises'den çek
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id',            we.id,
        'workout_id',    we.workout_id,
        'exercise_id',   we.exercise_id,
        'item_type',     we.item_type,
        'sets',          we.sets,
        'reps',          we.reps,
        'weight_kg',     we.weight_kg,
        'rest_seconds',  we.rest_seconds,
        'order_index',   we.order_index,
        'entry_type',    we.entry_type,
        'primary_value', we.primary_value,
        'exercises',     CASE WHEN e.id IS NOT NULL
                           THEN jsonb_build_object(
                                  'id', e.id, 'name', e.name,
                                  'body_part', e.body_part, 'target', e.target,
                                  'equipment', e.equipment, 'gif_url', e.gif_url,
                                  'secondary_muscles', e.secondary_muscles,
                                  'instructions', e.instructions
                                )
                           ELSE NULL
                         END
      ) ORDER BY we.order_index
    ), '[]'::jsonb)
      INTO v_exercises
      FROM public.workout_exercises we
      LEFT JOIN public.exercises e ON e.id = we.exercise_id
     WHERE we.workout_id = p_workout_id;

    RETURN jsonb_build_object(
      'source',       'template',
      'workout',      jsonb_build_object(
                        'id',                 v_workout.id,
                        'title',              v_workout.title,
                        'description',        v_workout.description,
                        'thumbnail_url',      v_workout.thumbnail_url,
                        'duration_minutes',   v_workout.duration_minutes,
                        'level',              v_workout.level,
                        'category',           v_workout.category,
                        'goal',               v_workout.goal,
                        'target_muscle_group', v_workout.target_muscle_group
                      ),
      'exercises',    v_exercises,
      'creator_role', 'trainer',
      'creator_name', NULL
    );
  END IF;

  -- ── 2) Fallback: user_workouts tablosu ──
  SELECT id, user_id, name, description, workout_type, level,
         target_area, goal, category, duration_minutes, created_at
    INTO v_workout
    FROM public.user_workouts
   WHERE id = p_workout_id;

  IF v_workout.id IS NULL THEN
    -- Antrenman hiçbir tabloda bulunamadı
    RETURN NULL;
  END IF;

  -- Egzersizleri user_workout_exercises'den çek (exercises join dahil)
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id',            uwe.id,
      'workout_id',    uwe.workout_id,
      'exercise_id',   uwe.exercise_id,
      'item_type',     uwe.item_type,
      'sets',          uwe.sets,
      'reps',          uwe.reps,
      'weight_kg',     uwe.weight_kg,
      'rest_seconds',  uwe.rest_seconds,
      'order_index',   uwe.order_index,
      'entry_type',    uwe.entry_type,
      'primary_value', uwe.primary_value,
      'exercises',     CASE WHEN e.id IS NOT NULL
                         THEN jsonb_build_object(
                                'id', e.id, 'name', e.name,
                                'body_part', e.body_part, 'target', e.target,
                                'equipment', e.equipment, 'gif_url', e.gif_url,
                                'secondary_muscles', e.secondary_muscles,
                                'instructions', e.instructions
                              )
                         ELSE NULL
                       END
    ) ORDER BY uwe.order_index
  ), '[]'::jsonb)
    INTO v_exercises
    FROM public.user_workout_exercises uwe
    LEFT JOIN public.exercises e ON e.id = uwe.exercise_id
   WHERE uwe.workout_id = p_workout_id;

  -- ── 3) Oluşturanın profil bilgisini çek ──
  SELECT role, first_name, last_name
    INTO v_creator
    FROM public.profiles
   WHERE id = v_workout.user_id;

  RETURN jsonb_build_object(
    'source',       'user_workout',
    'workout',      jsonb_build_object(
                      'id',               v_workout.id,
                      'title',            v_workout.name,         -- user_workouts 'name' kullanır
                      'description',      v_workout.description,
                      'thumbnail_url',    NULL,                   -- user_workouts'ta thumbnail yok
                      'duration_minutes', v_workout.duration_minutes,
                      'level',            v_workout.level,
                      'category',         v_workout.category,
                      'goal',             v_workout.goal,
                      'target_muscle_group', CASE
                                               WHEN v_workout.target_area IS NOT NULL
                                               THEN array_to_string(v_workout.target_area, ', ')
                                               ELSE NULL
                                             END
                    ),
    'exercises',    v_exercises,
    'creator_role', COALESCE(v_creator.role, 'member'),
    'creator_name', NULLIF(TRIM(
                      COALESCE(v_creator.first_name, '') || ' ' ||
                      COALESCE(v_creator.last_name, '')
                    ), '')
  );
END;
$$;


--
-- Name: get_user_league_status(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_league_status(p_user_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: get_user_performance_history(uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_performance_history(p_user_id uuid DEFAULT auth.uid(), p_season_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 12) RETURNS jsonb
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT public.get_performance_history(p_user_id, p_season_id, p_limit);
$$;


--
-- Name: get_user_performance_trend(uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_performance_trend(p_user_id uuid DEFAULT auth.uid(), p_season_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 12) RETURNS jsonb
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT public.get_performance_history(p_user_id, p_season_id, p_limit);
$$;


--
-- Name: get_user_rank(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_rank(p_user_id uuid, p_period text, p_date text DEFAULT NULL::text) RETURNS TABLE(user_rank bigint, user_score bigint, total_players bigint, workout_count bigint, total_minutes bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  RETURN QUERY
  WITH all_scores AS (
    SELECT
      ws.user_id AS uid,
      COUNT(*)::BIGINT AS wcount,
      COALESCE(SUM(ws.total_duration_seconds) / 60, 0)::BIGINT AS mins,
      COALESCE(SUM(ws.estimated_calories), 0)::BIGINT AS cals
    FROM public.workout_sessions ws
    WHERE
      ws.is_valid_for_streak = TRUE
      AND CASE
        WHEN p_period = 'monthly' AND p_date IS NOT NULL THEN
          to_char(ws.completed_at, 'YYYY-MM') = p_date
        WHEN p_period = 'yearly' AND p_date IS NOT NULL THEN
          to_char(ws.completed_at, 'YYYY') = p_date
        ELSE TRUE
      END
    GROUP BY ws.user_id
  ),
  ranked AS (
    SELECT
      a.uid,
      (a.wcount * 50 + a.mins * 2 + (a.cals * 0.1)::BIGINT) AS score,
      a.wcount,
      a.mins,
      ROW_NUMBER() OVER (
        ORDER BY (a.wcount * 50 + a.mins * 2 + (a.cals * 0.1)::BIGINT) DESC
      ) AS rn,
      COUNT(*) OVER () AS total
    FROM all_scores a
  )
  SELECT
    COALESCE(r.rn, 0)::BIGINT       AS user_rank,
    COALESCE(r.score, 0)::BIGINT    AS user_score,
    COALESCE(r.total, 0)::BIGINT    AS total_players,
    COALESCE(r.wcount, 0)::BIGINT   AS workout_count,
    COALESCE(r.mins, 0)::BIGINT     AS total_minutes
  FROM ranked r
  WHERE r.uid = p_user_id;
END;
$$;


--
-- Name: get_user_streak(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_streak(p_user_id uuid) RETURNS TABLE(current_streak integer, has_trained_today boolean)
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  v_today         DATE := CURRENT_DATE;
  v_streak        INT := 0;
  v_trained_today BOOLEAN := FALSE;
  v_check_date    DATE;
  v_found         BOOLEAN;
BEGIN
  -- Bugün geçerli antrenman yapılmış mı?
  SELECT EXISTS(
    SELECT 1 FROM public.workout_sessions ws
    WHERE ws.user_id = p_user_id
      AND ws.is_valid_for_streak = TRUE          -- ✅ Anti-cheat filtresi geri eklendi
      AND (ws.completed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today
    UNION ALL
    SELECT 1 FROM public.timer_sessions ts
    WHERE ts.user_id = p_user_id
      AND (ts.created_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today
    LIMIT 1
  ) INTO v_trained_today;

  -- Başlangıç noktası
  IF v_trained_today THEN
    v_check_date := v_today;
  ELSE
    v_check_date := v_today - 1;
  END IF;

  -- Geriye doğru ardışık günleri say
  LOOP
    SELECT EXISTS(
      SELECT 1 FROM public.workout_sessions ws
      WHERE ws.user_id = p_user_id
        AND ws.is_valid_for_streak = TRUE        -- ✅ Anti-cheat filtresi geri eklendi
        AND (ws.completed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_check_date
      UNION ALL
      SELECT 1 FROM public.timer_sessions ts
      WHERE ts.user_id = p_user_id
        AND (ts.created_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_check_date
      LIMIT 1
    ) INTO v_found;

    IF NOT v_found THEN EXIT; END IF;
    v_streak := v_streak + 1;
    v_check_date := v_check_date - 1;
  END LOOP;

  current_streak := v_streak;
  has_trained_today := v_trained_today;
  RETURN NEXT;
END;
$$;


--
-- Name: get_volume_trend(uuid, date, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_volume_trend(p_user_id uuid, p_date_from date DEFAULT NULL::date, p_date_to date DEFAULT NULL::date) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  v_from DATE;
  v_to   DATE;
BEGIN
  v_from := COALESCE(p_date_from, CURRENT_DATE - INTERVAL '30 days');
  v_to   := COALESCE(p_date_to, CURRENT_DATE);
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object('date', t.day::text, 'volume', t.vol) ORDER BY t.day)
    FROM (
      SELECT metric_date AS day, COALESCE(SUM(total_volume_kg), 0)::numeric(10,1) AS vol
      FROM public.workout_sessions
      WHERE user_id = p_user_id AND metric_date BETWEEN v_from AND v_to
      GROUP BY metric_date
    ) t
  ), '[]'::jsonb);
END;
$$;


--
-- Name: get_water_report(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_water_report(p_user_id uuid) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  v_today       DATE;
  v_target_ml   INT;
  v_weekly      JSONB;
  v_monthly     JSONB;
  v_yearly      JSONB;
  v_streak      INT := 0;
  v_avg_ml      INT := 0;
  v_total_l     NUMERIC := 0;
  v_record_ml   INT := 0;
  v_check_date  DATE;
  v_has_today   BOOLEAN;
  v_found       BOOLEAN;
BEGIN
  v_today := (now() AT TIME ZONE 'Europe/Istanbul')::DATE;
  SELECT COALESCE(us.water_target_ml, 3000)
  INTO v_target_ml
  FROM public.user_stats us
  WHERE us.user_id = p_user_id;
  IF v_target_ml IS NULL THEN v_target_ml := 3000; END IF;
  -- WEEKLY: Son 7 gün
  WITH days AS (
    SELECT generate_series(v_today - 6, v_today, '1 day'::interval)::DATE AS d
  ),
  totals AS (
    SELECT
      (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE AS ld,
      SUM(amount_ml)::INT AS ml
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE >= v_today - 6
    GROUP BY 1
  )
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'date', d.d, 'dow', EXTRACT(ISODOW FROM d.d)::INT,
      'consumed', COALESCE(t.ml, 0), 'target', v_target_ml
    ) ORDER BY d.d
  ), '[]'::jsonb)
  INTO v_weekly
  FROM days d LEFT JOIN totals t ON t.ld = d.d;
  -- MONTHLY: Son 30 gün
  WITH days AS (
    SELECT generate_series(v_today - 29, v_today, '1 day'::interval)::DATE AS d
  ),
  totals AS (
    SELECT
      (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE AS ld,
      SUM(amount_ml)::INT AS ml
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE >= v_today - 29
    GROUP BY 1
  )
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'date', d.d, 'consumed', COALESCE(t.ml, 0), 'target', v_target_ml
    ) ORDER BY d.d
  ), '[]'::jsonb)
  INTO v_monthly
  FROM days d LEFT JOIN totals t ON t.ld = d.d;
  -- YEARLY: Son 12 ay
  WITH months AS (
    SELECT generate_series(
      date_trunc('month', v_today - interval '11 months')::DATE,
      date_trunc('month', v_today)::DATE,
      '1 month'::interval
    )::DATE AS m
  ),
  avgs AS (
    SELECT
      date_trunc('month', (consumed_at AT TIME ZONE 'Europe/Istanbul'))::DATE AS mo,
      (SUM(amount_ml) / GREATEST(
        COUNT(DISTINCT (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE), 1
      ))::INT AS avg_ml
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND consumed_at >= date_trunc('month', v_today - interval '11 months')
    GROUP BY 1
  )
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'date', ms.m, 'month', EXTRACT(MONTH FROM ms.m)::INT,
      'consumed', COALESCE(a.avg_ml, 0), 'target', v_target_ml
    ) ORDER BY ms.m
  ), '[]'::jsonb)
  INTO v_yearly
  FROM months ms LEFT JOIN avgs a ON a.mo = ms.m;
  -- Rekor gün
  SELECT COALESCE(MAX(sub.day_total), 0)
  INTO v_record_ml
  FROM (
    SELECT SUM(amount_ml)::INT AS day_total
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
    GROUP BY (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE
  ) sub;
  -- Toplam & ortalama
  SELECT
    COALESCE(SUM(amount_ml)::NUMERIC / 1000.0, 0),
    COALESCE(
      CASE
        WHEN COUNT(DISTINCT (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE) > 0
        THEN (SUM(amount_ml) / COUNT(DISTINCT (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE))::INT
        ELSE 0
      END, 0)::INT
  INTO v_total_l, v_avg_ml
  FROM public.water_consumption_logs
  WHERE user_id = p_user_id;
  -- Su serisi
  SELECT EXISTS(
    SELECT 1 FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today
  ) INTO v_has_today;
  IF v_has_today THEN v_check_date := v_today;
  ELSE v_check_date := v_today - 1; END IF;
  LOOP
    SELECT EXISTS(
      SELECT 1 FROM public.water_consumption_logs
      WHERE user_id = p_user_id
        AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_check_date
      HAVING SUM(amount_ml) >= v_target_ml
    ) INTO v_found;
    IF NOT v_found THEN EXIT; END IF;
    v_streak := v_streak + 1;
    v_check_date := v_check_date - 1;
  END LOOP;
  RETURN jsonb_build_object(
    'weekly', v_weekly, 'monthly', v_monthly, 'yearly', v_yearly,
    'streak_days', v_streak, 'average_ml', v_avg_ml,
    'total_litres', ROUND(v_total_l, 1), 'record_ml', v_record_ml
  );
END;
$$;


--
-- Name: get_workout_heatmap(uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_workout_heatmap(p_user_id uuid, p_year integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
DECLARE
  v_year INT;
BEGIN
  v_year := COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::int);
  RETURN COALESCE((
    SELECT jsonb_agg(jsonb_build_object('date', h.day::text, 'count', h.cnt))
    FROM (
      SELECT metric_date AS day, COUNT(*)::int AS cnt
      FROM public.workout_sessions ws
      WHERE ws.user_id = p_user_id AND EXTRACT(YEAR FROM metric_date) = v_year
      GROUP BY metric_date
      UNION ALL
      SELECT created_at::date AS day, COUNT(*)::int AS cnt
      FROM public.timer_sessions ts
      WHERE ts.user_id = p_user_id AND EXTRACT(YEAR FROM created_at) = v_year
      GROUP BY created_at::date
    ) h
  ), '[]'::jsonb);
END;
$$;


--
-- Name: increment_idle_days(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_idle_days() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: mark_all_notifications_read(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.mark_all_notifications_read() RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  UPDATE public.notifications
  SET is_read = TRUE
  WHERE user_id = auth.uid()
    AND is_read = FALSE
    AND deleted_at IS NULL;
$$;


--
-- Name: notify_send_push(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.notify_send_push() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  _url         TEXT;
  _anon_key    TEXT;
  _payload     JSONB;
BEGIN
  -- ── Edge Function URL ──
  -- Supabase projesinin Edge Function endpoint'i.
  -- current_setting ile vault'tan veya config'ten alınabilir,
  -- burada sabit URL kullanıyoruz.
  _url := (
    SELECT decrypted_secret
    FROM vault.decrypted_secrets
    WHERE name = 'SUPABASE_URL'
    LIMIT 1
  );
  _anon_key := (
    SELECT decrypted_secret
    FROM vault.decrypted_secrets
    WHERE name = 'SUPABASE_ANON_KEY'
    LIMIT 1
  );
  -- Vault'ta değer yoksa doğrudan config'ten dene
  IF _url IS NULL THEN
    _url := current_setting('app.settings.supabase_url', TRUE);
  END IF;
  IF _anon_key IS NULL THEN
    _anon_key := current_setting('app.settings.supabase_anon_key', TRUE);
  END IF;
  -- URL hâlâ yoksa trigger'ı sessizce atla (hata fırlatma)
  IF _url IS NULL OR _anon_key IS NULL THEN
    RAISE WARNING '[send-push] SUPABASE_URL veya SUPABASE_ANON_KEY bulunamadı — bildirim gönderilmedi.';
    RETURN NEW;
  END IF;
  -- ── Webhook payload (Supabase standart formatı) ──
  _payload := jsonb_build_object(
    'type',   TG_OP,
    'table',  TG_TABLE_NAME,
    'schema', TG_TABLE_SCHEMA,
    'record', row_to_json(NEW)::JSONB
  );
  -- ── pg_net ile async HTTP POST ──
  PERFORM net.http_post(
    url     := _url || '/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer ' || _anon_key
    ),
    body    := _payload
  );
  RAISE LOG '[send-push] Webhook ateşlendi — notification_id=%, user_id=%',
    NEW.id, NEW.user_id;
  RETURN NEW;
END;
$$;


--
-- Name: FUNCTION notify_send_push(); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.notify_send_push() IS 'notifications INSERT → send-push Edge Function HTTP webhook trigger fonksiyonu';


--
-- Name: prevent_profile_role_escalation(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.prevent_profile_role_escalation() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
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
$$;


--
-- Name: process_automation_rules(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_automation_rules() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_rule record;
  v_tmpl record;
  v_event record;
  v_user record;
  v_assigned record;
  v_batch_id uuid;
  v_count int;
  v_hours_before int;
  v_days_inactive int;
  v_days_pending int;
  v_send_at_hour int;
  v_target_aud text;
  v_parsed_title text;
  v_parsed_msg text;
  v_parsed_route text;
  v_user_name text;
  v_processed_rules int := 0;
  v_total_notifs int := 0;
  v_rule_notif_count int := 0;
  v_count_24h int := 0;
  v_today_str text;
BEGIN
  v_today_str := to_char(CURRENT_DATE, 'YYYY-MM-DD');

  -- ── 1. Aktif Kuralları Döngüye Al ──
  FOR v_rule IN
    SELECT r.*, t.title_template, t.message_template
    FROM automation_rules r
    LEFT JOIN notification_templates t ON r.action_template_id = t.id
    WHERE r.is_active = true
  LOOP
    v_rule_notif_count := 0;
    v_target_aud := COALESCE(v_rule.target_audience_logic->>'audience', 'all');

    -- Şablon yoksa varsayılan metinleri ata
    v_parsed_title := COALESCE(v_rule.title_template, 'Etkinlik Başladı! 🚀');
    v_parsed_msg := COALESCE(v_rule.message_template, 'Beklenen an geldi! {etkinlik_adi} başladı, hemen katılım göster!');

    -- ──────────────────────────────────────────────────────────────────────────
    -- SENARYO A: Yaklaşan Etkinlik Hatırlatması (event_reminder)
    -- ──────────────────────────────────────────────────────────────────────────
    IF v_rule.trigger_type = 'event_reminder' THEN
      v_hours_before := COALESCE((v_rule.conditions->>'hours_before')::int, 24);

      FOR v_event IN
        SELECT e.id, e.title, e.event_date, e.location
        FROM community_events e
        WHERE e.is_active = true
          AND (
            e.event_date BETWEEN NOW() + ((v_hours_before - 1) || ' hours')::interval AND NOW() + (v_hours_before || ' hours')::interval
            OR e.event_date BETWEEN (NOW() AT TIME ZONE 'Europe/Istanbul') + ((v_hours_before - 1) || ' hours')::interval AND (NOW() AT TIME ZONE 'Europe/Istanbul') + (v_hours_before || ' hours')::interval
          )
      LOOP
        FOR v_user IN
          SELECT DISTINCT p.id, p.first_name, p.last_name
          FROM profiles p
          JOIN event_participants ep ON ep.user_id = p.id
          WHERE ep.event_id = v_event.id
            AND COALESCE(p.is_active, true) = true
            AND NOT EXISTS (
              SELECT 1 FROM automation_logs al
              WHERE al.rule_id = v_rule.id
                AND al.user_id = p.id
                AND al.entity_id = v_event.id::text
            )
        LOOP
          v_user_name := COALESCE(NULLIF(TRIM(CONCAT(COALESCE(v_user.first_name, ''), ' ', COALESCE(v_user.last_name, ''))), ''), 'Değerli Üyemiz');

          v_parsed_title := REPLACE(COALESCE(v_rule.title_template, '📅 Yaklaşan Etkinlik: {etkinlik_adi}'), '{etkinlik_adi}', COALESCE(v_event.title, ''));
          v_parsed_title := REPLACE(v_parsed_title, '{event_name}', COALESCE(v_event.title, ''));
          v_parsed_title := REPLACE(v_parsed_title, '{kullanici_adi}', v_user_name);
          v_parsed_title := REPLACE(v_parsed_title, '{user_name}', v_user_name);

          v_parsed_msg := REPLACE(COALESCE(v_rule.message_template, '{etkinlik_adi} etkinliği yaklaşıyor! Tarih: {tarih_saat}, Konum: {lokasyon}'), '{etkinlik_adi}', COALESCE(v_event.title, ''));
          v_parsed_msg := REPLACE(v_parsed_msg, '{event_name}', COALESCE(v_event.title, ''));
          v_parsed_msg := REPLACE(v_parsed_msg, '{lokasyon}', COALESCE(v_event.location, 'Merkez'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{location}', COALESCE(v_event.location, 'Merkez'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{tarih_saat}', to_char(v_event.event_date AT TIME ZONE 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{start_time}', to_char(v_event.event_date AT TIME ZONE 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{kullanici_adi}', v_user_name);
          v_parsed_msg := REPLACE(v_parsed_msg, '{user_name}', v_user_name);

          v_parsed_route := COALESCE(v_rule.action_route, '/events/{event_id}');
          v_parsed_route := REPLACE(v_parsed_route, '{event_id}', v_event.id::text);

          INSERT INTO notification_batches (title, message, type, action_route, target_audience, specific_user_id, sent_by, total_recipients, status, rule_id)
          VALUES (v_parsed_title, v_parsed_msg, 'social', v_parsed_route, 'specific', v_user.id, 'automation_engine', 1, 'sent', v_rule.id)
          RETURNING id INTO v_batch_id;

          INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
          VALUES (v_user.id, v_parsed_title, v_parsed_msg, 'social', v_parsed_route, v_batch_id);

          INSERT INTO automation_logs (rule_id, user_id, entity_id, triggered_at)
          VALUES (v_rule.id, v_user.id, v_event.id::text, NOW())
          ON CONFLICT (rule_id, user_id, entity_id)
          DO UPDATE SET triggered_at = NOW();

          v_total_notifs := v_total_notifs + 1;
          v_rule_notif_count := v_rule_notif_count + 1;
        END LOOP;
      END LOOP;

    -- ──────────────────────────────────────────────────────────────────────────
    -- SENARYO B: Etkinlik Başladı Anlık Bildirimi (event_started)
    -- ──────────────────────────────────────────────────────────────────────────
    ELSIF v_rule.trigger_type = 'event_started' THEN
      FOR v_event IN
        SELECT e.id, e.title, e.event_date, e.location, e.duration_minutes
        FROM community_events e
        WHERE e.is_active = true
          AND (
            e.event_date <= (NOW() + INTERVAL '5 minutes')
            OR e.event_date <= ((NOW() AT TIME ZONE 'Europe/Istanbul') + INTERVAL '5 minutes')
          )
          AND e.event_date >= (NOW() - INTERVAL '24 hours')
      LOOP
        FOR v_user IN
          SELECT DISTINCT p.id, p.first_name, p.last_name
          FROM profiles p
          JOIN event_participants ep ON ep.user_id = p.id
          WHERE ep.event_id = v_event.id
            AND COALESCE(p.is_active, true) = true
            AND NOT EXISTS (
              SELECT 1 FROM automation_logs al
              WHERE al.rule_id = v_rule.id
                AND al.user_id = p.id
                AND al.entity_id = v_event.id::text
            )
        LOOP
          v_user_name := COALESCE(NULLIF(TRIM(CONCAT(COALESCE(v_user.first_name, ''), ' ', COALESCE(v_user.last_name, ''))), ''), 'Değerli Üyemiz');

          v_parsed_title := REPLACE(COALESCE(v_rule.title_template, 'Etkinlik Başladı! 🚀'), '{etkinlik_adi}', COALESCE(v_event.title, ''));
          v_parsed_title := REPLACE(v_parsed_title, '{event_name}', COALESCE(v_event.title, ''));
          v_parsed_title := REPLACE(v_parsed_title, '{kullanici_adi}', v_user_name);
          v_parsed_title := REPLACE(v_parsed_title, '{user_name}', v_user_name);

          v_parsed_msg := REPLACE(COALESCE(v_rule.message_template, 'Beklenen an geldi! {etkinlik_adi} an itibarıyla başlıyor, hemen katılım göster!'), '{etkinlik_adi}', COALESCE(v_event.title, ''));
          v_parsed_msg := REPLACE(v_parsed_msg, '{event_name}', COALESCE(v_event.title, ''));
          v_parsed_msg := REPLACE(v_parsed_msg, '{lokasyon}', COALESCE(v_event.location, 'Merkez'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{location}', COALESCE(v_event.location, 'Merkez'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{tarih_saat}', to_char(v_event.event_date AT TIME ZONE 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{start_time}', to_char(v_event.event_date AT TIME ZONE 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'));
          v_parsed_msg := REPLACE(v_parsed_msg, '{kullanici_adi}', v_user_name);
          v_parsed_msg := REPLACE(v_parsed_msg, '{user_name}', v_user_name);

          v_parsed_route := COALESCE(v_rule.action_route, '/events/{event_id}');
          v_parsed_route := REPLACE(v_parsed_route, '{event_id}', v_event.id::text);

          INSERT INTO notification_batches (title, message, type, action_route, target_audience, specific_user_id, sent_by, total_recipients, status, rule_id)
          VALUES (v_parsed_title, v_parsed_msg, 'social', v_parsed_route, 'specific', v_user.id, 'automation_engine', 1, 'sent', v_rule.id)
          RETURNING id INTO v_batch_id;

          INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
          VALUES (v_user.id, v_parsed_title, v_parsed_msg, 'social', v_parsed_route, v_batch_id);

          INSERT INTO automation_logs (rule_id, user_id, entity_id, triggered_at)
          VALUES (v_rule.id, v_user.id, v_event.id::text, NOW())
          ON CONFLICT (rule_id, user_id, entity_id)
          DO UPDATE SET triggered_at = NOW();

          v_total_notifs := v_total_notifs + 1;
          v_rule_notif_count := v_rule_notif_count + 1;
        END LOOP;
      END LOOP;

    -- ──────────────────────────────────────────────────────────────────────────
    -- SENARYO C: Hareketsiz Kullanıcı İkazı (inactivity_alert)
    -- ──────────────────────────────────────────────────────────────────────────
    ELSIF v_rule.trigger_type = 'inactivity_alert' THEN
      v_days_inactive := COALESCE((v_rule.conditions->>'days_inactive')::int, 7);

      FOR v_user IN
        SELECT p.id, p.first_name, p.last_name
        FROM profiles p
        WHERE p.is_active = true
          AND p.created_at <= NOW() - (v_days_inactive || ' days')::interval
          AND NOT EXISTS (
            SELECT 1 FROM workout_sessions ws
            WHERE ws.user_id = p.id
              AND (
                (ws.completed_at IS NOT NULL AND ws.completed_at >= NOW() - (v_days_inactive || ' days')::interval)
                OR (ws.created_at >= NOW() - (v_days_inactive || ' days')::interval)
              )
          )
          AND NOT EXISTS (
            SELECT 1 FROM automation_logs al
            WHERE al.rule_id = v_rule.id
              AND al.user_id = p.id
              AND al.triggered_at > NOW() - (v_days_inactive || ' days')::interval
          )
        LIMIT 100
      LOOP
        v_user_name := COALESCE(NULLIF(TRIM(CONCAT(COALESCE(v_user.first_name, ''), ' ', COALESCE(v_user.last_name, ''))), ''), 'Değerli Üyemiz');

        v_parsed_title := REPLACE(COALESCE(v_rule.title_template, 'Seni Özledik {kullanici_adi}!'), '{kullanici_adi}', v_user_name);
        v_parsed_title := REPLACE(v_parsed_title, '{user_name}', v_user_name);

        v_parsed_msg := REPLACE(COALESCE(v_rule.message_template, 'Spordan biraz uzak kaldın, hemen antrenmana başla ve formunu koru!'), '{kullanici_adi}', v_user_name);
        v_parsed_msg := REPLACE(v_parsed_msg, '{user_name}', v_user_name);

        v_parsed_route := COALESCE(v_rule.action_route, '/workouts');

        INSERT INTO notification_batches (title, message, type, action_route, target_audience, specific_user_id, sent_by, total_recipients, status, rule_id)
        VALUES (v_parsed_title, v_parsed_msg, 'reminder', v_parsed_route, 'specific', v_user.id, 'automation_engine', 1, 'sent', v_rule.id)
        RETURNING id INTO v_batch_id;

        INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
        VALUES (v_user.id, v_parsed_title, v_parsed_msg, 'reminder', v_parsed_route, v_batch_id);

        INSERT INTO automation_logs (rule_id, user_id, entity_id, triggered_at)
        VALUES (v_rule.id, v_user.id, 'INACTIVE_' || v_today_str, NOW())
        ON CONFLICT (rule_id, user_id, entity_id)
        DO UPDATE SET triggered_at = NOW();

        v_total_notifs := v_total_notifs + 1;
        v_rule_notif_count := v_rule_notif_count + 1;
      END LOOP;

    -- ──────────────────────────────────────────────────────────────────────────
    -- SENARYO D: Doğum Günü Kutlaması (birthday_wish)
    -- ──────────────────────────────────────────────────────────────────────────
    ELSIF v_rule.trigger_type = 'birthday_wish' THEN
      v_send_at_hour := COALESCE((v_rule.conditions->>'send_at_hour')::int, 9);

      IF EXTRACT(HOUR FROM NOW()) >= v_send_at_hour THEN
        FOR v_user IN
          SELECT p.id, p.first_name, p.last_name
          FROM profiles p
          WHERE p.is_active = true
            AND p.date_of_birth IS NOT NULL
            AND EXTRACT(MONTH FROM p.date_of_birth) = EXTRACT(MONTH FROM CURRENT_DATE)
            AND EXTRACT(DAY   FROM p.date_of_birth) = EXTRACT(DAY   FROM CURRENT_DATE)
            AND NOT EXISTS (
              SELECT 1 FROM automation_logs al
              WHERE al.rule_id = v_rule.id
                AND al.user_id = p.id
                AND al.entity_id = 'BIRTHDAY_' || v_today_str
            )
        LOOP
          v_user_name := COALESCE(NULLIF(TRIM(CONCAT(COALESCE(v_user.first_name, ''), ' ', COALESCE(v_user.last_name, ''))), ''), 'Üyemiz');

          v_parsed_title := REPLACE(COALESCE(v_rule.title_template, 'İyi ki Doğdun {kullanici_adi}! 🎂'), '{kullanici_adi}', v_user_name);
          v_parsed_title := REPLACE(v_parsed_title, '{user_name}', v_user_name);

          v_parsed_msg := REPLACE(COALESCE(v_rule.message_template, 'Yeni yaşında sağlık, mutluluk ve bol spor dolu günler dileriz! 🎉'), '{kullanici_adi}', v_user_name);
          v_parsed_msg := REPLACE(v_parsed_msg, '{user_name}', v_user_name);

          v_parsed_route := COALESCE(v_rule.action_route, '/profile');

          INSERT INTO notification_batches (title, message, type, action_route, target_audience, specific_user_id, sent_by, total_recipients, status, rule_id)
          VALUES (v_parsed_title, v_parsed_msg, 'social', v_parsed_route, 'specific', v_user.id, 'automation_engine', 1, 'sent', v_rule.id)
          RETURNING id INTO v_batch_id;

          INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
          VALUES (v_user.id, v_parsed_title, v_parsed_msg, 'social', v_parsed_route, v_batch_id);

          INSERT INTO automation_logs (rule_id, user_id, entity_id, triggered_at)
          VALUES (v_rule.id, v_user.id, 'BIRTHDAY_' || v_today_str, NOW())
          ON CONFLICT (rule_id, user_id, entity_id)
          DO UPDATE SET triggered_at = NOW();

          v_total_notifs := v_total_notifs + 1;
          v_rule_notif_count := v_rule_notif_count + 1;
        END LOOP;
      END IF;

    -- ──────────────────────────────────────────────────────────────────────────
    -- SENARYO E: Bekleyen Antrenman Uyarısı (pending_workout)
    -- ──────────────────────────────────────────────────────────────────────────
    ELSIF v_rule.trigger_type = 'pending_workout' THEN
      v_days_pending := COALESCE((v_rule.conditions->>'days_pending')::int, 3);

      FOR v_assigned IN
        SELECT aw.id as assignment_id, aw.member_id as user_id, aw.created_at, aw.title as workout_title, p.first_name, p.last_name
        FROM assigned_workouts aw
        JOIN profiles p ON aw.member_id = p.id
        LEFT JOIN workout_sessions ws ON (ws.source_workout_id = aw.id AND ws.user_id = aw.member_id)
        WHERE aw.status = 'active'
          AND aw.created_at <= NOW() - (v_days_pending || ' days')::interval
          AND ws.id IS NULL
          AND NOT EXISTS (
            SELECT 1 FROM automation_logs al
            WHERE al.rule_id = v_rule.id
              AND al.user_id = aw.member_id
              AND al.entity_id = aw.id::text
              AND al.triggered_at > NOW() - INTERVAL '24 hours'
          )
      LOOP
        v_user_name := COALESCE(NULLIF(TRIM(CONCAT(COALESCE(v_assigned.first_name, ''), ' ', COALESCE(v_assigned.last_name, ''))), ''), 'Sporcu');

        v_parsed_title := REPLACE(COALESCE(v_rule.title_template, '🏋️ Bekleyen Antrenmanın Var!'), '{antrenman_adi}', COALESCE(v_assigned.workout_title, 'Antrenman'));
        v_parsed_title := REPLACE(v_parsed_title, '{workout_title}', COALESCE(v_assigned.workout_title, 'Antrenman'));
        v_parsed_title := REPLACE(v_parsed_title, '{kullanici_adi}', v_user_name);
        v_parsed_title := REPLACE(v_parsed_title, '{user_name}', v_user_name);

        v_parsed_msg := REPLACE(COALESCE(v_rule.message_template, '{antrenman_adi} antrenmanın seni bekliyor, hedeflerine bir adım daha yaklaş!'), '{antrenman_adi}', COALESCE(v_assigned.workout_title, 'Antrenman'));
        v_parsed_msg := REPLACE(v_parsed_msg, '{workout_title}', COALESCE(v_assigned.workout_title, 'Antrenman'));
        v_parsed_msg := REPLACE(v_parsed_msg, '{kullanici_adi}', v_user_name);
        v_parsed_msg := REPLACE(v_parsed_msg, '{user_name}', v_user_name);

        v_parsed_route := COALESCE(v_rule.action_route, '/workouts/{workout_id}');
        v_parsed_route := REPLACE(v_parsed_route, '{workout_id}', v_assigned.assignment_id::text);

        INSERT INTO notification_batches (title, message, type, action_route, target_audience, specific_user_id, sent_by, total_recipients, status, rule_id)
        VALUES (v_parsed_title, v_parsed_msg, 'workout', v_parsed_route, 'specific', v_assigned.user_id, 'automation_engine', 1, 'sent', v_rule.id)
        RETURNING id INTO v_batch_id;

        INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
        VALUES (v_assigned.user_id, v_parsed_title, v_parsed_msg, 'workout', v_parsed_route, v_batch_id);

        INSERT INTO automation_logs (rule_id, user_id, entity_id, triggered_at)
        VALUES (v_rule.id, v_assigned.user_id, v_assigned.assignment_id::text, NOW())
        ON CONFLICT (rule_id, user_id, entity_id)
        DO UPDATE SET triggered_at = NOW();

        v_total_notifs := v_total_notifs + 1;
        v_rule_notif_count := v_rule_notif_count + 1;
      END LOOP;
    END IF;

    -- Son 24 saatte bu kural için oluşturulan toplam log/bildirim sayısını hesapla
    SELECT COUNT(*) INTO v_count_24h
    FROM automation_logs
    WHERE rule_id = v_rule.id
      AND triggered_at >= NOW() - INTERVAL '24 hours';

    -- Kuralın son çalışma zamanını, son çalışmadaki bildirim sayısını ve 24 saatlik toplamı güncelle
    UPDATE automation_rules
    SET last_run_at = NOW(),
        last_run_notif_count = v_rule_notif_count,
        last_24h_notif_count = v_count_24h,
        updated_at = NOW()
    WHERE id = v_rule.id;

    v_processed_rules := v_processed_rules + 1;
  END LOOP;

  RETURN jsonb_build_object(
    'processed_rules', v_processed_rules,
    'total_notifications_sent', v_total_notifs,
    'executed_at', NOW()
  );
END;
$$;


--
-- Name: process_placement_promotions(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_placement_promotions() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_week_key text;
    v_season_id int;
    v_promoted_count int := 0;
    v_reset_count int := 0;
    v_promoted_user_ids uuid[] := ARRAY[]::uuid[];
    v_user_rec record;
    v_initial_score numeric := 0;
    v_current_week_score numeric := 0;
    v_target_league_id int;
    v_target_tier int;
BEGIN
    SELECT id INTO v_season_id
    FROM public.seasons
    WHERE is_active = true
    ORDER BY id DESC
    LIMIT 1;

    v_week_key := public.get_current_week_key();

    FOR v_user_rec IN
        SELECT 
            p.id, 
            p.first_name, 
            p.last_name, 
            p.email,
            COALESCE(p.placement_start_date, p.created_at) AS effective_start_date
        FROM public.profiles p
        WHERE p.league_status = 'placement'
          AND (now() - COALESCE(p.placement_start_date, p.created_at)) >= INTERVAL '7 days'
    LOOP
        BEGIN
            SELECT COALESCE(SUM(effort_value), 0) INTO v_initial_score
            FROM public.effort_logs
            WHERE user_id = v_user_rec.id;

            IF v_initial_score <= 0 THEN
                UPDATE public.profiles
                SET 
                    placement_start_date = now(),
                    updated_at = now()
                WHERE id = v_user_rec.id;

                v_reset_count := v_reset_count + 1;
            ELSE
                IF v_initial_score >= 500 THEN
                    v_target_tier := 4; -- Zirve Ligi
                ELSIF v_initial_score >= 300 THEN
                    v_target_tier := 3; -- Elit Ligi
                ELSIF v_initial_score >= 100 THEN
                    v_target_tier := 2; -- Katalizör Ligi
                ELSE
                    v_target_tier := 1; -- Momentum Ligi
                END IF;

                SELECT id INTO v_target_league_id
                FROM public.leagues
                WHERE tier = v_target_tier
                LIMIT 1;

                SELECT COALESCE(SUM(effort_value), 0) INTO v_current_week_score
                FROM public.effort_logs
                WHERE user_id = v_user_rec.id
                  AND week_key = v_week_key;

                INSERT INTO public.league_memberships (
                    user_id,
                    league_id,
                    season_id,
                    week_key,
                    final_score,
                    joined_at,
                    promoted,
                    relegated
                ) VALUES (
                    v_user_rec.id,
                    v_target_league_id,
                    v_season_id,
                    v_week_key,
                    v_current_week_score,
                    now(),
                    false,
                    false
                )
                ON CONFLICT (user_id, week_key)
                DO UPDATE SET
                    league_id = EXCLUDED.league_id,
                    season_id = EXCLUDED.season_id,
                    final_score = EXCLUDED.final_score;

                UPDATE public.profiles
                SET
                    league_status = 'active',
                    placement_start_date = NULL,
                    updated_at = now()
                WHERE id = v_user_rec.id;

                v_promoted_count := v_promoted_count + 1;
                v_promoted_user_ids := array_append(v_promoted_user_ids, v_user_rec.id);
            END IF;

        EXCEPTION
            WHEN OTHERS THEN
                RAISE WARNING 'Kullanıcı % yerleştirme terfisinde hata: %', v_user_rec.id, SQLERRM;
        END;
    END LOOP;

    RETURN jsonb_build_object(
        'success', true,
        'promoted_count', v_promoted_count,
        'reset_count', v_reset_count,
        'week_key', v_week_key,
        'season_id', v_season_id,
        'promoted_user_ids', v_promoted_user_ids,
        'executed_at', now()
    );
END;
$$;


--
-- Name: process_rival_alerts(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_rival_alerts() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  -- Eşik sabitleri
  c_promotion_threshold  CONSTANT INT := 20;
  c_relegation_threshold CONSTANT INT := 15;
  c_rival_threshold      CONSTANT INT := 10;
  c_dynamic_pct          CONSTANT NUMERIC := 0.10;
  c_scan_range           CONSTANT INT := 5;
  c_anti_spam_hours      CONSTANT INT := 72;

  v_current_week   TEXT;
  v_cohort         RECORD;
  v_member         RECORD;
  v_league         RECORD;
  v_cohort_avg     NUMERIC;
  v_dynamic_thresh NUMERIC;
  v_effective_thresh NUMERIC;
  v_score_above    NUMERIC;
  v_score_below    NUMERIC;
  v_diff_to_promo  NUMERIC;
  v_diff_to_releg  NUMERIC;
  v_prefs_enabled  BOOLEAN;
  v_alert_type     TEXT;
  v_alert_body     TEXT;
  v_total_alerts   INT := 0;
  v_promo_boundary INT;
  v_releg_boundary INT;
BEGIN
  -- Güncel hafta anahtarı
  v_current_week := to_char(CURRENT_DATE, 'IYYY') || '-W' || to_char(CURRENT_DATE, 'IW');

  -- Her aktif kohort için
  FOR v_cohort IN
    SELECT DISTINCT cohort_id
    FROM league_memberships
    WHERE week_key = v_current_week
      AND status = 'active'
  LOOP
    -- Kohortun lig bilgisini al
    SELECT l.* INTO v_league
    FROM leagues l
    JOIN league_memberships lm ON lm.league_id = l.id
    WHERE lm.cohort_id = v_cohort.cohort_id::TEXT
      AND lm.week_key = v_current_week
    LIMIT 1;

    IF v_league IS NULL THEN
      CONTINUE;
    END IF;

    v_promo_boundary := v_league.promote_top;
    v_releg_boundary := v_league.relegate_bottom;

    -- Kohort üyeleri
    FOR v_member IN
      SELECT
        lm.user_id,
        COALESCE(ws.total_score, 0) AS score,
        ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC) AS rank,
        COUNT(*) OVER () AS total_count,
        AVG(COALESCE(ws.total_score, 0)) OVER () AS avg_score,
        p.full_name
      FROM league_memberships lm
      LEFT JOIN weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_current_week
      LEFT JOIN profiles p ON p.user_id = lm.user_id
      WHERE lm.cohort_id = v_cohort.cohort_id::TEXT
    LOOP
      -- Kullanıcının bildirim tercihi (oyunlaştırma in-app)
      SELECT in_app_gamification_enabled INTO v_prefs_enabled
      FROM user_notification_preferences
      WHERE user_id = v_member.user_id;

      -- Tercih yoksa varsayılan TRUE
      IF v_prefs_enabled IS NULL THEN
        v_prefs_enabled := TRUE;
      END IF;

      -- Bildirimler kapalıysa atla
      IF NOT v_prefs_enabled THEN
        CONTINUE;
      END IF;

      -- Dinamik eşik hesapla
      v_cohort_avg := COALESCE(v_member.avg_score, 0);
      v_dynamic_thresh := v_cohort_avg * c_dynamic_pct;
      v_effective_thresh := LEAST(c_rival_threshold, v_dynamic_thresh);
      IF v_effective_thresh < 3 THEN v_effective_thresh := 3; END IF;

      v_alert_type := NULL;
      v_alert_body := NULL;

      -- ═══ KONTROL 1: Terfiye yakınlık ═══
      IF v_promo_boundary > 0 AND v_member.rank > v_promo_boundary
         AND v_member.rank <= (v_promo_boundary + c_scan_range) THEN

        SELECT COALESCE(ws.total_score, 0) INTO v_score_above
        FROM league_memberships lm2
        LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
        WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
          AND lm2.user_id != v_member.user_id
        ORDER BY COALESCE(ws.total_score, 0) DESC
        OFFSET (v_promo_boundary - 1)
        LIMIT 1;

        v_diff_to_promo := COALESCE(v_score_above, 0) - v_member.score;

        IF v_diff_to_promo >= 0 AND v_diff_to_promo <= c_promotion_threshold THEN
          v_alert_type := 'promotion_opportunity';
          v_alert_body := 'Terfi çizgisine sadece ' || v_diff_to_promo::INT || ' puan uzaktasın! 🔥';
        END IF;
      END IF;

      -- ═══ KONTROL 2: Düşme tehlikesi ═══
      IF v_alert_type IS NULL
         AND v_releg_boundary > 0
         AND v_member.rank > (v_member.total_count - v_releg_boundary) THEN

        v_diff_to_releg := 0;
        IF v_member.total_count - v_releg_boundary > 0 THEN
          SELECT COALESCE(ws.total_score, 0) INTO v_score_above
          FROM league_memberships lm2
          LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
          WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
            AND lm2.user_id != v_member.user_id
          ORDER BY COALESCE(ws.total_score, 0) DESC
          OFFSET (v_member.total_count - v_releg_boundary - 1)
          LIMIT 1;

          v_diff_to_releg := v_member.score - COALESCE(v_score_above, 0);
        END IF;

        IF v_diff_to_releg <= c_relegation_threshold THEN
          v_alert_type := 'relegation_risk';
          v_alert_body := 'Düşme bölgesine sadece ' || GREATEST(v_diff_to_releg, 0)::INT || ' puan kaldı! ⚠️';
        END IF;
      END IF;

      -- ═══ KONTROL 3: Rakip yakınlığı ═══
      IF v_alert_type IS NULL THEN
        SELECT COALESCE(ws.total_score, 0) INTO v_score_above
        FROM league_memberships lm2
        LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
        WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
          AND lm2.user_id != v_member.user_id
        ORDER BY COALESCE(ws.total_score, 0) DESC
        OFFSET (v_member.rank - 2)
        LIMIT 1;

        IF v_score_above IS NOT NULL THEN
          IF (v_score_above - v_member.score) <= v_effective_thresh
             AND (v_score_above - v_member.score) > 0 THEN
            v_alert_type := 'rival_close';
            v_alert_body := 'Üstündeki rakibinle aranızda sadece '
                            || (v_score_above - v_member.score)::INT || ' puan var! 💪';
          END IF;
        END IF;
      END IF;

      -- ═══ BİLDİRİM OLUŞTUR (anti-spam kontrollü) ═══
      IF v_alert_type IS NOT NULL THEN
        -- 72 saatlik anti-spam
        IF NOT EXISTS (
          SELECT 1 FROM notifications
          WHERE user_id = v_member.user_id
            AND type = v_alert_type
            AND created_at > NOW() - INTERVAL '1 hour' * c_anti_spam_hours
        ) THEN
          INSERT INTO notifications (user_id, type, title, body)
          VALUES (
            v_member.user_id,
            v_alert_type,
            'Lig Durumu',
            v_alert_body
          );
          v_total_alerts := v_total_alerts + 1;
        END IF;
      END IF;

    END LOOP; -- member loop
  END LOOP; -- cohort loop

  RETURN jsonb_build_object(
    'week_key', v_current_week,
    'total_alerts_sent', v_total_alerts,
    'processed_at', now()
  );
END;
$$;


--
-- Name: process_scheduled_notifications(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_scheduled_notifications() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_batch         record;
  v_count         int;
  v_processed     int := 0;
  v_total_notifs  int := 0;
BEGIN
  -- ── Zamanı gelmiş pending batch'leri kilitle ──
  FOR v_batch IN
    SELECT id, title, message, type, action_route,
           target_audience, specific_user_id
    FROM notification_batches
    WHERE status = 'pending'
      AND scheduled_at IS NOT NULL
      AND scheduled_at <= now()
    ORDER BY scheduled_at ASC
    FOR UPDATE SKIP LOCKED
  LOOP
    -- ── Batch'i "processing" olarak işaretle (çift işlemeyi engelle) ──
    UPDATE notification_batches
    SET status = 'processing'
    WHERE id = v_batch.id;
    -- ── Hedef kitleye göre bildirim satırları oluştur ──
    INSERT INTO notifications (user_id, title, message, type, action_route, batch_id)
    SELECT p.id, v_batch.title, v_batch.message, v_batch.type,
           v_batch.action_route, v_batch.id
    FROM profiles p
    WHERE
      CASE v_batch.target_audience
        WHEN 'all'         THEN true
        WHEN 'active'      THEN p.is_active = true
        WHEN 'digital'     THEN p.is_active = true AND p.membership_type = 'digital'
        WHEN 'club'        THEN p.is_active = true AND p.membership_type = 'club'
        WHEN 'birthday'    THEN
          p.is_active = true
          AND p.date_of_birth IS NOT NULL
          AND EXTRACT(MONTH FROM p.date_of_birth) = EXTRACT(MONTH FROM CURRENT_DATE)
          AND EXTRACT(DAY   FROM p.date_of_birth) = EXTRACT(DAY   FROM CURRENT_DATE)
        WHEN 'inactive_7d' THEN
          p.is_active = true
          AND (p.last_active_at IS NULL OR p.last_active_at < NOW() - INTERVAL '7 days')
        WHEN 'specific'    THEN p.id = v_batch.specific_user_id
      END;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    -- ── Batch'i "sent" olarak güncelle + alıcı sayısını yaz ──
    UPDATE notification_batches
    SET status = 'sent',
        total_recipients = v_count
    WHERE id = v_batch.id;
    v_processed := v_processed + 1;
    v_total_notifs := v_total_notifs + v_count;
  END LOOP;
  RETURN jsonb_build_object(
    'processed_batches', v_processed,
    'total_notifications', v_total_notifs,
    'executed_at', now()
  );
END;
$$;


--
-- Name: process_seasonal_reset(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_seasonal_reset() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_season        RECORD;
  v_current_week  TEXT;
  v_next_week     TEXT;
  v_new_season_id INT;
  v_champion      RECORD;
BEGIN
  v_current_week := public.get_current_week_key();
  v_next_week := to_char(
    (now() AT TIME ZONE 'Europe/Istanbul') + interval '7 days',
    'IYYY-"W"IW'
  );

  SELECT * INTO v_season FROM public.seasons WHERE is_active = TRUE LIMIT 1;
  IF v_season IS NULL THEN RETURN; END IF;

  -- ═══════════════════════════════════════════
  -- ADIM 1: Zirve şampiyonlarına rozet ver
  -- Son haftadaki Zirve ligi üyelerinin en iyileri
  -- ═══════════════════════════════════════════

  FOR v_champion IN
    SELECT lm.user_id, lm.final_rank, lm.final_score
    FROM public.league_memberships lm
    WHERE lm.league_id = 4  -- Zirve
      AND lm.week_key = v_current_week
      AND lm.final_rank = 1 -- 1. sıra
    ORDER BY lm.final_score DESC
    LIMIT 10  -- Çoklu cohort olabilir — her cohort'un 1.'si
  LOOP
    PERFORM public.award_badge(
      v_champion.user_id,
      'season_champion',
      jsonb_build_object(
        'season_number', v_season.season_number,
        'final_score', v_champion.final_score,
        'final_rank', v_champion.final_rank
      )
    );

    -- Şampiyonluk bildirimi
    INSERT INTO public.notifications (user_id, title, message, type, action_route)
    VALUES (
      v_champion.user_id,
      '🏆 Sezon Şampiyonu!',
      'Sezon ' || v_season.season_number || ' Zirve Lig şampiyonu oldun! Bu nişan profilinde kalıcı olarak görünecek.',
      'achievement',
      '/badges'
    );
  END LOOP;

  -- ═══════════════════════════════════════════
  -- ADIM 2: Mevcut sezonu kapat
  -- ═══════════════════════════════════════════

  UPDATE public.seasons SET
    is_active = FALSE,
    ended_at = now(),
    end_week_key = v_current_week
  WHERE id = v_season.id;

  -- ═══════════════════════════════════════════
  -- ADIM 3: Yeni sezonu başlat
  -- ═══════════════════════════════════════════

  INSERT INTO public.seasons (season_number, start_week_key, is_active, weeks_elapsed)
  VALUES (v_season.season_number + 1, v_next_week, TRUE, 0)
  RETURNING id INTO v_new_season_id;

  -- ═══════════════════════════════════════════
  -- ADIM 4: Tüm aktif kullanıcıları gözlem periyoduna al
  -- ═══════════════════════════════════════════

  UPDATE public.profiles SET
    league_status = 'placement',
    placement_start_date = CURRENT_DATE
  WHERE league_status = 'active';

  -- Sezon sıfırlama bildirimi (tüm aktif kullanıcılara)
  INSERT INTO public.notifications (user_id, title, message, type, action_route)
  SELECT
    p.id,
    '🔄 Yeni Sezon Başladı!',
    'Sezon ' || (v_season.season_number + 1) || ' başladı! Herkes yeniden gözlem periyodundan geçecek. En iyi performansını göster!',
    'system',
    '/league'
  FROM public.profiles p
  WHERE p.league_status = 'placement'
    AND p.onboarding_completed = TRUE;

  RAISE LOG '[Season Reset] Sezon % kapatıldı, Sezon % başlatıldı.',
    v_season.season_number, v_season.season_number + 1;
END;
$$;


--
-- Name: process_weekly_league_cycle(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_weekly_league_cycle(p_closing_week_key text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_closing_week_key text;
    v_next_week_key text;
    v_season_id int;
    v_processed_count int := 0;
    v_promoted_count int := 0;
    v_relegated_count int := 0;
    v_retained_count int := 0;
    v_league record;
    v_total_league_members int;
BEGIN
    -- 1. Kapanan ve Yeni Hafta Anahtarını Dinamik Belirle
    v_closing_week_key := COALESCE(p_closing_week_key, public.get_current_week_key());
    
    -- Dinamik Sonraki ISO Hafta Anahtarı: Kapanan haftaya tam 7 gün ekleyerek hesapla
    v_next_week_key := to_char(to_date(REPLACE(v_closing_week_key, '-W', '') || '1', 'IYYYIWID') + INTERVAL '7 days', 'IYYY') 
                       || '-W' 
                       || to_char(to_date(REPLACE(v_closing_week_key, '-W', '') || '1', 'IYYYIWID') + INTERVAL '7 days', 'IW');

    -- Aktif sezonu al
    SELECT id INTO v_season_id 
    FROM public.seasons 
    WHERE is_active = true 
    ORDER BY id DESC 
    LIMIT 1;

    -- 2. Her lig için global sıralamaya göre terfi ve düşme bayraklarını hesapla
    FOR v_league IN 
        SELECT id, name, tier, promote_top, relegate_bottom, max_capacity 
        FROM public.leagues 
        ORDER BY tier DESC
    LOOP
        -- İlgili ligdeki toplam üye sayısı
        SELECT COUNT(*) INTO v_total_league_members
        FROM public.league_memberships
        WHERE league_id = v_league.id
          AND week_key = v_closing_week_key;

        IF v_total_league_members > 0 THEN
            -- CTE ile o haftaki tüm üyeleri league_id bazında final_score DESC ile sırala (RANK())
            -- ve promote_top / relegate_bottom kurallarına göre promoted, relegated ve final_rank'i güncelle
            -- Çakışma Kalkanı: computed_rank > v_league.promote_top kontrolü ile aynı anda hem terfi hem düşme önlenir
            WITH ranked AS (
                SELECT 
                    id AS membership_id,
                    RANK() OVER (ORDER BY COALESCE(final_score, 0) DESC, joined_at ASC) AS computed_rank
                FROM public.league_memberships
                WHERE league_id = v_league.id
                  AND week_key = v_closing_week_key
            ),
            eval_flags AS (
                SELECT 
                    membership_id,
                    computed_rank,
                    CASE 
                        WHEN v_league.promote_top > 0 AND computed_rank <= v_league.promote_top AND v_league.tier < 4 THEN true 
                        ELSE false 
                    END AS is_promoted,
                    CASE 
                        WHEN v_league.relegate_bottom > 0 
                             AND v_total_league_members > v_league.relegate_bottom 
                             AND computed_rank > (v_total_league_members - v_league.relegate_bottom) 
                             AND computed_rank > v_league.promote_top
                             AND v_league.tier > 1 THEN true 
                        ELSE false 
                    END AS is_relegated
                FROM ranked
            )
            UPDATE public.league_memberships m
            SET 
                final_rank = e.computed_rank,
                promoted = e.is_promoted,
                relegated = e.is_relegated
            FROM eval_flags e
            WHERE m.id = e.membership_id;

            -- 3. Yeni haftaya (v_next_week_key) kullanıcıları transfer et
            -- Terfi edenler tier + 1'e, düşenler tier - 1'e, kalanlar aynı lige aktarılır
            -- Güvenli ON CONFLICT: doğrudan (user_id, week_key)
            INSERT INTO public.league_memberships (
                user_id,
                league_id,
                season_id,
                week_key,
                final_score,
                joined_at,
                promoted,
                relegated
            )
            SELECT 
                m.user_id,
                CASE 
                    WHEN m.promoted = true THEN (SELECT id FROM public.leagues WHERE tier = v_league.tier + 1 LIMIT 1)
                    WHEN m.relegated = true THEN (SELECT id FROM public.leagues WHERE tier = v_league.tier - 1 LIMIT 1)
                    ELSE v_league.id
                END AS target_league_id,
                v_season_id,
                v_next_week_key,
                0 AS final_score,
                now() AS joined_at,
                false AS promoted,
                false AS relegated
            FROM public.league_memberships m
            WHERE m.league_id = v_league.id
              AND m.week_key = v_closing_week_key
            ON CONFLICT (user_id, week_key)
            DO UPDATE SET
                league_id = EXCLUDED.league_id,
                season_id = EXCLUDED.season_id;

            -- İstatistik sayaçları
            SELECT 
                v_processed_count + v_total_league_members,
                v_promoted_count + COUNT(*) FILTER (WHERE promoted = true),
                v_relegated_count + COUNT(*) FILTER (WHERE relegated = true),
                v_retained_count + COUNT(*) FILTER (WHERE promoted = false AND relegated = false)
            INTO 
                v_processed_count,
                v_promoted_count,
                v_relegated_count,
                v_retained_count
            FROM public.league_memberships
            WHERE league_id = v_league.id
              AND week_key = v_closing_week_key;

        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'success', true,
        'closing_week_key', v_closing_week_key,
        'next_week_key', v_next_week_key,
        'season_id', v_season_id,
        'processed_members_count', v_processed_count,
        'promoted_count', v_promoted_count,
        'relegated_count', v_relegated_count,
        'retained_count', v_retained_count,
        'executed_at', now()
    );
END;
$$;


--
-- Name: rollback_effort_score(text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.rollback_effort_score(p_source_id text DEFAULT NULL::text, p_source_type text DEFAULT NULL::text, p_log_id text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_log record;
BEGIN
  -- Parametreleri kontrol et ve log kaydini bul
  IF p_log_id IS NOT NULL THEN
    SELECT * INTO v_log 
    FROM public.effort_logs 
    WHERE id = p_log_id::UUID AND user_id = v_user_id;
  ELSIF p_source_id IS NOT NULL AND p_source_type IS NOT NULL THEN
    SELECT * INTO v_log 
    FROM public.effort_logs 
    WHERE user_id = v_user_id 
      AND source_type = p_source_type 
      AND source_id = p_source_id::UUID;
  ELSE
    RETURN jsonb_build_object('success', false, 'code', 'INVALID_PARAMS', 'message', 'Provide either log_id or (source_id and source_type)');
  END IF;

  -- Eger kayit bulunamadiysa
  IF v_log IS NULL THEN
    RETURN jsonb_build_object('success', false, 'code', 'LOG_NOT_FOUND');
  END IF;

  -- weekly_scores tablosundan silinen eforu dus
  UPDATE public.weekly_scores
  SET 
    total_score = GREATEST(0, total_score - v_log.effort_value),
    breakdown = jsonb_set(
      breakdown,
      array[v_log.source_type],
      to_jsonb(GREATEST(0, COALESCE((breakdown->>v_log.source_type)::numeric, 0) - v_log.effort_value))
    )
  WHERE user_id = v_user_id AND week_key = v_log.week_key;

  -- effort_logs kaydini sil
  DELETE FROM public.effort_logs WHERE id = v_log.id;

  RETURN jsonb_build_object(
    'success', true, 
    'rolled_back_value', v_log.effort_value
  );
END;
$$;


--
-- Name: rollback_effort_score(text, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.rollback_effort_score(p_source_id text DEFAULT NULL::text, p_source_type text DEFAULT NULL::text, p_log_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
    v_orig_log record;
    v_is_already_rolled_back boolean := false;
    v_rollback_log_id uuid;
    v_rollback_source_type text;
    v_reversed_effort_value numeric;
    v_target_week_key text;
    v_target_user_id uuid;
    v_log_date date;
    
    -- Yeniden hesaplama değişkenleri
    v_raw_total numeric := 0;
    v_breakdown_workout numeric := 0;
    v_breakdown_timer numeric := 0;
    v_breakdown_water numeric := 0;
    v_breakdown_measurement numeric := 0;
    v_breakdown_streak numeric := 0;
    v_decay_applied numeric := 0;
    v_new_total_score numeric := 0;
    v_breakdown jsonb;
BEGIN
    -- ── 1. Strict Null Guard / Parametre Validasyonu ─────────────────────
    IF p_log_id IS NULL AND (p_source_id IS NULL OR p_source_type IS NULL) THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'MISSING_PARAMETERS',
            'message', 'Eksik parametre: p_log_id veya (p_source_id ve p_source_type) belirtilmelidir.'
        );
    END IF;

    -- ── 2. Orijinal Efor Kaydını Bulma ────────────────────────────────────
    IF p_log_id IS NOT NULL THEN
        SELECT * INTO v_orig_log
        FROM public.effort_logs
        WHERE id = p_log_id;
    ELSE
        SELECT * INTO v_orig_log
        FROM public.effort_logs
        WHERE source_id = p_source_id
          AND source_type = p_source_type
          AND (raw_data->>'is_rollback' IS NULL OR raw_data->>'is_rollback' != 'true')
        ORDER BY created_at DESC
        LIMIT 1;
    END IF;

    IF v_orig_log.id IS NULL THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'LOG_NOT_FOUND',
            'message', 'İptal edilecek orijinal efor kaydı bulunamadı.'
        );
    END IF;

    -- Rollback kaydının kendisi tekrar rollback edilemez
    IF (v_orig_log.source_type LIKE '%_rollback') OR (v_orig_log.raw_data->>'is_rollback' = 'true') THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'INVALID_TARGET',
            'message', 'Geri alma (rollback) kaydı tekrar geri alınamaz.'
        );
    END IF;

    -- ── 3. Idempotency Kontrolü (Mükerrer Silme Koruması) ─────────────────
    SELECT EXISTS (
        SELECT 1
        FROM public.effort_logs
        WHERE (raw_data->>'original_log_id' = v_orig_log.id::text)
           OR (
               v_orig_log.source_id IS NOT NULL 
               AND source_id = v_orig_log.source_id 
               AND source_type = (v_orig_log.source_type || '_rollback')
           )
    ) INTO v_is_already_rolled_back;

    IF v_is_already_rolled_back THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'ALREADY_ROLLED_BACK',
            'message', 'Bu efor kaydı için zaten bir geri alma (rollback) işlemi yapılmış.'
        );
    END IF;

    -- ── 4. Değişkenlerin Hazırlanması (Historical Week Key Bağlantısı) ─────
    v_target_user_id := v_orig_log.user_id;
    v_target_week_key := v_orig_log.week_key;
    v_rollback_source_type := v_orig_log.source_type || '_rollback';
    v_reversed_effort_value := -1 * ABS(v_orig_log.effort_value);
    v_log_date := (v_orig_log.created_at AT TIME ZONE 'Europe/Istanbul')::date;

    -- ── 5. Ters Kayıt (Negative Audit Log) INSERT ─────────────────────────
    INSERT INTO public.effort_logs (
        user_id,
        source_type,
        source_id,
        effort_source,
        effort_value,
        raw_data,
        week_key,
        created_at
    ) VALUES (
        v_target_user_id,
        v_rollback_source_type,
        v_orig_log.source_id,
        'rollback',
        v_reversed_effort_value,
        jsonb_build_object(
            'is_rollback', true,
            'original_log_id', v_orig_log.id,
            'original_source_type', v_orig_log.source_type,
            'original_effort_value', v_orig_log.effort_value,
            'reason', 'Aktivite iptali / Storno rollback',
            'rolled_back_at', now()
        ),
        v_target_week_key,
        now()
    ) RETURNING id INTO v_rollback_log_id;

    -- ── 6. Kota Geri Alma (user_quotas Tablosu) ───────────────────────────
    IF v_orig_log.source_type IN ('workout', 'timer') THEN
        UPDATE public.user_quotas
        SET workouts_today_count = GREATEST(0, workouts_today_count - 1)
        WHERE user_id = v_target_user_id
          AND (workouts_today_date = v_log_date OR workouts_today_count > 0);
    ELSIF v_orig_log.source_type = 'water' THEN
        UPDATE public.user_quotas
        SET last_water_reward_date = NULL
        WHERE user_id = v_target_user_id
          AND last_water_reward_date = v_log_date;
    ELSIF v_orig_log.source_type = 'measurement' THEN
        UPDATE public.user_quotas
        SET last_measurement_reward_date = NULL
        WHERE user_id = v_target_user_id
          AND last_measurement_reward_date = v_log_date;
    END IF;

    -- ── 7. Geçmiş Hafta Bütünlüğüyle (Historical Week) Skor Yeniden Hesaplama 
    SELECT 
        COALESCE(SUM(effort_value), 0),
        COALESCE(SUM(CASE WHEN source_type LIKE 'workout%' THEN effort_value ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN source_type LIKE 'timer%' THEN effort_value ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN source_type LIKE 'water%' THEN effort_value ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN source_type LIKE 'measurement%' THEN effort_value ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN source_type LIKE 'streak%' THEN effort_value ELSE 0 END), 0)
    INTO 
        v_raw_total,
        v_breakdown_workout,
        v_breakdown_timer,
        v_breakdown_water,
        v_breakdown_measurement,
        v_breakdown_streak
    FROM public.effort_logs
    WHERE user_id = v_target_user_id
      AND week_key = v_target_week_key;

    -- İlgili haftadaki mevcut decay cezasını al
    SELECT COALESCE(decay_applied, 0) INTO v_decay_applied
    FROM public.weekly_scores
    WHERE user_id = v_target_user_id
      AND week_key = v_target_week_key;

    -- Nihai toplam skor (0'ın altına düşmez)
    v_new_total_score := GREATEST(0, v_raw_total - v_decay_applied);

    v_breakdown := jsonb_build_object(
        'workout', GREATEST(0, v_breakdown_workout),
        'timer', GREATEST(0, v_breakdown_timer),
        'water', GREATEST(0, v_breakdown_water),
        'measurement', GREATEST(0, v_breakdown_measurement),
        'streak', GREATEST(0, v_breakdown_streak),
        'decay', v_decay_applied
    );

    -- ── 8. league_memberships Tablosunu Güncelle ──────────────────────────
    UPDATE public.league_memberships
    SET final_score = v_new_total_score
    WHERE user_id = v_target_user_id
      AND week_key = v_target_week_key;

    -- ── 9. weekly_scores Tablosunu Güncelle (UPSERT) ──────────────────────
    INSERT INTO public.weekly_scores (
        user_id,
        week_key,
        total_score,
        breakdown,
        decay_applied,
        last_activity
    ) VALUES (
        v_target_user_id,
        v_target_week_key,
        v_new_total_score,
        v_breakdown,
        v_decay_applied,
        now()
    )
    ON CONFLICT (user_id, week_key)
    DO UPDATE SET
        total_score = EXCLUDED.total_score,
        breakdown = EXCLUDED.breakdown,
        decay_applied = EXCLUDED.decay_applied,
        last_activity = EXCLUDED.last_activity;

    -- ── 10. Başarılı Sonuç Döndür ─────────────────────────────────────────
    RETURN jsonb_build_object(
        'success', true,
        'code', 'ROLLBACK_SUCCESSFUL',
        'message', 'Efor kaydı başarıyla storno edildi ve lig puanı güncellendi.',
        'rollback_log_id', v_rollback_log_id,
        'user_id', v_target_user_id,
        'week_key', v_target_week_key,
        'new_total_score', v_new_total_score,
        'reversed_points', ABS(v_orig_log.effort_value)
    );

EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object(
            'success', false,
            'code', 'INTERNAL_ERROR',
            'message', SQLERRM
        );
END;
$$;


--
-- Name: soft_delete_notification(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.soft_delete_notification(p_notification_id uuid) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  UPDATE public.notifications
  SET deleted_at = NOW()
  WHERE id = p_notification_id
    AND user_id = auth.uid()
    AND deleted_at IS NULL;
$$;


--
-- Name: FUNCTION soft_delete_notification(p_notification_id uuid); Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON FUNCTION public.soft_delete_notification(p_notification_id uuid) IS 'Bildirimi soft-delete ile siler. SECURITY DEFINER — RLS bypass, auth.uid() ile IDOR korumalı.';


--
-- Name: sync_water_to_daily_metrics(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.sync_water_to_daily_metrics() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_user_id      UUID;
  v_date         DATE;
  v_total_liters NUMERIC(4,2);
  v_water_goal   NUMERIC(4,2);
BEGIN
  -- Etkilenen kullanıcı ve gün
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date := (OLD.consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE;
  ELSE
    v_user_id := NEW.user_id;
    v_date := (NEW.consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE;
  END IF;

  -- ═══ GUARD: Kullanıcı hâlâ var mı? (CASCADE silme sırasında yoksa dur) ═══
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = v_user_id) THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
  END IF;

  -- O günün toplam ml'sini hesapla ve litre'ye çevir
  SELECT COALESCE(SUM(amount_ml)::NUMERIC / 1000.0, 0.0)::NUMERIC(4,2)
  INTO v_total_liters
  FROM public.water_consumption_logs
  WHERE user_id = v_user_id
    AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_date;

  -- Kullanıcının su hedefini çek (litre cinsinden)
  SELECT COALESCE(water_target_ml, 3000)::NUMERIC / 1000.0
  INTO v_water_goal
  FROM public.user_stats
  WHERE user_id = v_user_id;

  -- Hedef bulunamazsa varsayılan
  IF v_water_goal IS NULL THEN
    v_water_goal := 3.0;
  END IF;

  -- daily_user_metrics'e UPSERT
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
$$;


--
-- Name: to_utc_date(timestamp with time zone); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.to_utc_date(ts timestamp with time zone) RETURNS date
    LANGUAGE sql IMMUTABLE PARALLEL SAFE
    SET search_path TO 'public'
    AS $$ SELECT (ts AT TIME ZONE 'UTC')::date $$;


--
-- Name: trg_effort_on_timer(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_effort_on_timer() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: trg_effort_on_workout(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_effort_on_workout() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: trg_measurement_effort_check(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_measurement_effort_check() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: trg_protect_crash_logs(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_protect_crash_logs() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_recent_count INT;
BEGIN
  -- 1) Boyut sınırlaması: Dev boyutlu logların veritabanını şişirmesini engelle
  IF length(NEW.error_message) > 2000 THEN
    NEW.error_message := substring(NEW.error_message from 1 for 2000) || '... [TRUNCATED]';
  END IF;

  IF NEW.stack_trace IS NOT NULL AND length(NEW.stack_trace) > 4000 THEN
    NEW.stack_trace := substring(NEW.stack_trace from 1 for 4000) || '... [TRUNCATED]';
  END IF;

  -- 2) Flooding Koruması: Aynı hata son 1 dakikada 5'ten fazla geldiyse ekleme yapma (silent drop)
  IF current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    SELECT COUNT(*)
    INTO v_recent_count
    FROM public.app_crash_logs
    WHERE created_at > (now() - interval '1 minute')
      AND (
        (user_id IS NULL AND NEW.user_id IS NULL) OR
        (user_id = NEW.user_id)
      )
      AND error_message = NEW.error_message;

    IF v_recent_count >= 5 THEN
      -- Depolama tasarrufu için mükerrer logu yut
      RETURN NULL;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;


--
-- Name: trg_secure_workout_metrics(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_secure_workout_metrics() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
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
$$;


--
-- Name: trg_timer_sync_fn(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_timer_sync_fn() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_user_id UUID;
  v_date    DATE;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date    := COALESCE(OLD.metric_date, CURRENT_DATE);
  ELSE
    v_user_id := NEW.user_id;
    v_date    := COALESCE(NEW.metric_date, CURRENT_DATE);
  END IF;

  PERFORM public.update_user_daily_metrics(v_user_id, v_date);

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trg_water_effort_check(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_water_effort_check() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: trg_workout_sync_fn(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_workout_sync_fn() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_user_id UUID;
  v_date    DATE;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date    := COALESCE(OLD.metric_date, CURRENT_DATE);
  ELSE
    v_user_id := NEW.user_id;
    v_date    := COALESCE(NEW.metric_date, CURRENT_DATE);
  END IF;

  PERFORM public.update_user_daily_metrics(v_user_id, v_date);

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trigger_push_notification(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trigger_push_notification() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_fcm_token   text;
  v_edge_url    text;
  v_service_key text;
  v_payload     jsonb;
BEGIN
  -- ── 1. Kullanıcının FCM token'ını al ──
  SELECT fcm_token INTO v_fcm_token
  FROM profiles
  WHERE id = NEW.user_id;
  -- Token yoksa push gönderme, sessizce çık
  IF v_fcm_token IS NULL OR v_fcm_token = '' THEN
    RETURN NEW;
  END IF;
  -- ── 2. Edge Function URL'sini oluştur ──
  -- Supabase proje ayarlarından alınan URL
  -- NOT: Bu değerleri Vault secrets veya config'den almak daha güvenlidir,
  -- ancak pg_net triggerlarında en pratik yol sabit URL'dir.
  v_edge_url := current_setting('app.settings.edge_function_url', true);
  -- Fallback: Eğer config yoksa varsayılan URL kullan
  IF v_edge_url IS NULL OR v_edge_url = '' THEN
    v_edge_url := 'https://YOUR_PROJECT_REF.supabase.co/functions/v1/send-push-notification';
  END IF;
  -- ── 3. Service role key (Edge Function auth için) ──
  v_service_key := current_setting('app.settings.service_role_key', true);
  IF v_service_key IS NULL OR v_service_key = '' THEN
    v_service_key := 'YOUR_SERVICE_ROLE_KEY';
  END IF;
  -- ── 4. Payload oluştur ──
  v_payload := jsonb_build_object(
    'record', jsonb_build_object(
      'id',           NEW.id,
      'user_id',      NEW.user_id,
      'title',        NEW.title,
      'message',      NEW.message,
      'type',         NEW.type,
      'action_route', NEW.action_route,
      'fcm_token',    v_fcm_token
    )
  );
  -- ── 5. pg_net ile async HTTP POST ──
  PERFORM extensions.http_post(
    url     := v_edge_url,
    body    := v_payload::text,
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer ' || v_service_key
    )
  );
  RETURN NEW;
END;
$$;


--
-- Name: update_assigned_workouts_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_assigned_workouts_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: update_daily_metrics_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_daily_metrics_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: update_event_attendee_count(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_event_attendee_count() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE community_events
    SET current_attendees = current_attendees + 1
    WHERE id = NEW.event_id;
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE community_events
    SET current_attendees = GREATEST(current_attendees - 1, 0)
    WHERE id = OLD.event_id;
    RETURN OLD;
  END IF;
  RETURN NULL;
END;
$$;


--
-- Name: update_fcm_token(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_fcm_token(p_token text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  UPDATE profiles
  SET fcm_token = p_token
  WHERE id = auth.uid();
END;
$$;


--
-- Name: update_featured_contents_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_featured_contents_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: update_legal_documents_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_legal_documents_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: update_user_daily_metrics(uuid, date); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_user_daily_metrics(p_user_id uuid, p_date date) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_total_mins INT;
  v_total_cals INT;
  v_workout_goal INT;
  v_cal_goal INT;
BEGIN
  -- ═══ GUARD: Kullanıcı hâlâ var mı? (CASCADE silme sırasında yoksa dur) ═══
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_user_id) THEN
    RETURN;
  END IF;

  -- Toplam workout + timer dakikaları ve kalorileri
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
$$;


--
-- Name: update_user_workout(uuid, uuid, text, text, integer, text, text[], text, text, integer, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_user_workout(p_workout_id uuid, p_user_id uuid, p_name text, p_description text DEFAULT NULL::text, p_workout_type integer DEFAULT 0, p_level text DEFAULT 'Başlangıç'::text, p_target_area text[] DEFAULT '{}'::text[], p_goal text DEFAULT 'Kilo Vermek'::text, p_category text DEFAULT 'Kuvvet'::text, p_duration_minutes integer DEFAULT 10, p_exercises jsonb DEFAULT '[]'::jsonb) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
  v_exercise JSONB;
  v_index    INT := 0;
BEGIN
  -- ── 1) Ana kaydı güncelle (IDOR koruması: user_id eşleşmeli) ──
  UPDATE user_workouts
  SET
    name             = p_name,
    description      = p_description,
    workout_type     = p_workout_type,
    level            = p_level,
    target_area      = p_target_area,
    goal             = p_goal,
    category         = p_category,
    duration_minutes = p_duration_minutes
  WHERE id = p_workout_id
    AND user_id = p_user_id;
  -- Eğer hiçbir satır güncellenmezse → yetki yok veya kayıt bulunamadı
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;
  -- ── 2) Eski egzersizleri sil ──
  DELETE FROM user_workout_exercises
  WHERE workout_id = p_workout_id;
  -- ── 3) Yeni egzersizleri insert et ──
  FOR v_exercise IN SELECT * FROM jsonb_array_elements(p_exercises)
  LOOP
    INSERT INTO user_workout_exercises (
      workout_id,
      exercise_id,
      item_type,
      sets,
      reps,
      weight_kg,
      rest_seconds,
      order_index,
      entry_type,
      primary_value
    ) VALUES (
      p_workout_id,
      (v_exercise ->> 'exerciseId')::UUID,
      COALESCE(v_exercise ->> 'itemType', 'exercise'),
      COALESCE((v_exercise ->> 'sets')::INT, 3),
      COALESCE((v_exercise ->> 'reps')::INT, 12),
      COALESCE((v_exercise ->> 'weightKg')::DOUBLE PRECISION, 0.0),
      COALESCE((v_exercise ->> 'restSeconds')::INT, 30),
      v_index,
      COALESCE((v_exercise ->> 'entryType')::INT, 0),
      COALESCE((v_exercise ->> 'primaryValue')::INT, 12)
    );
    v_index := v_index + 1;
  END LOOP;
  RETURN TRUE;
END;
$$;


--
-- Name: update_workouts_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_workouts_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: upsert_effort_log(uuid, text, uuid, numeric, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.upsert_effort_log(p_user_id uuid, p_source_type text, p_source_id uuid, p_effort_value numeric, p_raw_data jsonb DEFAULT NULL::jsonb) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
$$;


--
-- Name: _email_check_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._email_check_rate_limits (
    client_ip text NOT NULL,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    request_count integer DEFAULT 1 NOT NULL
);


--
-- Name: timer_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.timer_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    module_type text NOT NULL,
    config jsonb DEFAULT '{}'::jsonb NOT NULL,
    total_duration_seconds integer DEFAULT 0 NOT NULL,
    round_count integer DEFAULT 0,
    avg_round_seconds numeric(10,2) DEFAULT 0,
    round_logs jsonb DEFAULT '[]'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    estimated_calories integer DEFAULT 0 NOT NULL,
    rpe_level text,
    heart_rate_avg integer,
    metric_date date DEFAULT CURRENT_DATE,
    workout_name text,
    workout_note text
);


--
-- Name: workout_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.workout_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    workout_name text NOT NULL,
    source_type text DEFAULT 'free'::text NOT NULL,
    source_workout_id uuid,
    total_duration_seconds integer DEFAULT 0 NOT NULL,
    total_volume_kg double precision DEFAULT 0,
    exercise_count integer DEFAULT 0,
    completed_exercise_count integer DEFAULT 0,
    difficulty text DEFAULT 'Orta Seviye'::text,
    estimated_calories integer DEFAULT 0,
    exercises_data jsonb DEFAULT '[]'::jsonb,
    exercise_results jsonb DEFAULT '{}'::jsonb,
    started_at timestamp with time zone,
    completed_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    rpe_level text,
    heart_rate_avg integer,
    metric_date date DEFAULT CURRENT_DATE,
    is_valid_for_streak boolean DEFAULT false NOT NULL,
    target_muscles text[] DEFAULT '{}'::text[],
    location text DEFAULT 'gym'::text,
    workout_notes text
);


--
-- Name: COLUMN workout_sessions.workout_notes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.workout_sessions.workout_notes IS 'Kullanıcının antrenman sırasında girdiği açıklama/not.';


--
-- Name: activity_logs_view; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.activity_logs_view WITH (security_invoker='true') AS
 SELECT timer_sessions.id,
    timer_sessions.user_id,
    'timer'::text AS activity_type,
    timer_sessions.module_type AS activity_subtype,
    COALESCE(
        CASE timer_sessions.module_type
            WHEN 'amrap'::text THEN 'AMRAP'::text
            WHEN 'forTime'::text THEN 'For Time'::text
            WHEN 'emom'::text THEN 'EMOM'::text
            WHEN 'tabata'::text THEN 'Tabata'::text
            ELSE NULL::text
        END, 'Timer'::text) AS display_name,
    timer_sessions.total_duration_seconds,
    timer_sessions.round_count AS primary_metric,
    (0)::double precision AS total_volume,
    0 AS exercise_count,
    COALESCE(NULLIF(timer_sessions.estimated_calories, 0), (GREATEST(round((((timer_sessions.total_duration_seconds)::numeric / 60.0) * (7)::numeric)), (0)::numeric))::integer) AS estimated_calories,
    timer_sessions.config AS detail_data,
    timer_sessions.round_logs AS detail_logs,
    NULL::text AS difficulty,
    timer_sessions.rpe_level,
    timer_sessions.heart_rate_avg,
    '{}'::text[] AS target_muscles,
    NULL::text AS location,
    timer_sessions.workout_note AS workout_notes,
    timer_sessions.created_at AS completed_at,
    timer_sessions.created_at
   FROM public.timer_sessions
UNION ALL
 SELECT workout_sessions.id,
    workout_sessions.user_id,
    'workout'::text AS activity_type,
    workout_sessions.source_type AS activity_subtype,
    workout_sessions.workout_name AS display_name,
    workout_sessions.total_duration_seconds,
    workout_sessions.completed_exercise_count AS primary_metric,
    workout_sessions.total_volume_kg AS total_volume,
    workout_sessions.exercise_count,
    workout_sessions.estimated_calories,
    workout_sessions.exercise_results AS detail_data,
    workout_sessions.exercises_data AS detail_logs,
    workout_sessions.difficulty,
    workout_sessions.rpe_level,
    workout_sessions.heart_rate_avg,
    workout_sessions.target_muscles,
    workout_sessions.location,
    workout_sessions.workout_notes,
    workout_sessions.completed_at,
    workout_sessions.created_at
   FROM public.workout_sessions;


--
-- Name: profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profiles (
    id uuid NOT NULL,
    first_name text,
    last_name text,
    date_of_birth date,
    gender text,
    avatar_url text,
    role text DEFAULT 'member'::text NOT NULL,
    onboarding_completed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    is_privacy_enabled boolean DEFAULT false NOT NULL,
    phone_number text,
    allow_calls boolean DEFAULT false NOT NULL,
    allow_sms boolean DEFAULT false NOT NULL,
    allow_email boolean DEFAULT false NOT NULL,
    membership_type text DEFAULT 'digital'::text NOT NULL,
    membership_end_date timestamp with time zone,
    membership_start_date timestamp with time zone,
    is_active boolean DEFAULT true NOT NULL,
    last_active_at timestamp with time zone,
    fcm_token text,
    is_beta_tester boolean DEFAULT false NOT NULL,
    email text,
    weight_unit text DEFAULT 'kg'::text NOT NULL,
    distance_unit text DEFAULT 'km'::text NOT NULL,
    league_status text DEFAULT 'placement'::text NOT NULL,
    placement_start_date date,
    CONSTRAINT chk_distance_unit CHECK ((distance_unit = ANY (ARRAY['km'::text, 'mi'::text]))),
    CONSTRAINT chk_gender CHECK ((gender = ANY (ARRAY['male'::text, 'female'::text, 'prefer_not_to_say'::text]))),
    CONSTRAINT chk_profiles_phone_format CHECK (((phone_number IS NULL) OR (phone_number ~ '^\+90[0-9]{10}$'::text))),
    CONSTRAINT chk_weight_unit CHECK ((weight_unit = ANY (ARRAY['kg'::text, 'lbs'::text]))),
    CONSTRAINT profiles_league_status_check CHECK ((league_status = ANY (ARRAY['placement'::text, 'active'::text, 'inactive'::text]))),
    CONSTRAINT profiles_membership_type_check CHECK ((membership_type = ANY (ARRAY['digital'::text, 'club'::text]))),
    CONSTRAINT profiles_role_check CHECK ((role = ANY (ARRAY['member'::text, 'trainer'::text, 'admin'::text])))
);


--
-- Name: COLUMN profiles.weight_unit; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.profiles.weight_unit IS 'Kullanıcının ağırlık birimi tercihi: kg veya lbs';


--
-- Name: COLUMN profiles.distance_unit; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.profiles.distance_unit IS 'Kullanıcının mesafe birimi tercihi: km veya mi';


--
-- Name: COLUMN profiles.league_status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.profiles.league_status IS 'Lig durumu: placement (gözlem), active (ligde), inactive (pasif).';


--
-- Name: COLUMN profiles.placement_start_date; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.profiles.placement_start_date IS 'Gözlem periyodu başlangıç tarihi. 7 gün sonra lige yerleştirilir.';


--
-- Name: admin_members_view; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.admin_members_view WITH (security_invoker='true') AS
 SELECT p.id,
    p.first_name,
    p.last_name,
    p.avatar_url,
    p.role,
    p.membership_type,
    p.membership_start_date,
    p.membership_end_date,
    p.is_active,
    p.phone_number,
    p.gender,
    p.date_of_birth,
    p.onboarding_completed,
    p.is_privacy_enabled,
    p.allow_calls,
    p.allow_sms,
    p.allow_email,
    p.created_at,
    p.updated_at,
    u.email
   FROM (public.profiles p
     JOIN auth.users u ON ((p.id = u.id)));


--
-- Name: app_crash_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_crash_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    error_message text NOT NULL,
    stack_trace text,
    error_source text DEFAULT 'unknown'::text NOT NULL,
    app_version text,
    build_number text,
    current_route text,
    device_model text,
    os_name text,
    os_version text,
    device_brand text,
    severity text DEFAULT 'error'::text NOT NULL,
    extra_data jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: app_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    key text NOT NULL,
    value text,
    metadata jsonb DEFAULT '{}'::jsonb,
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: assigned_workout_exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.assigned_workout_exercises (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    assigned_workout_id uuid NOT NULL,
    exercise_id uuid,
    custom_sets integer DEFAULT 3 NOT NULL,
    custom_reps text DEFAULT '12'::text NOT NULL,
    custom_weight numeric(6,2),
    custom_rest_time integer DEFAULT 60 NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    is_completed boolean DEFAULT false NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE assigned_workout_exercises; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.assigned_workout_exercises IS 'Atanan antrenman programının üyeye özel egzersiz detayları: kişisel set, tekrar, ağırlık (kg) ve dinlenme süreleri.';


--
-- Name: COLUMN assigned_workout_exercises.custom_weight; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.assigned_workout_exercises.custom_weight IS 'Kilogram (kg) cinsinden ağırlık. NULL ise vücut ağırlığı veya ağırlıksız egzersiz.';


--
-- Name: assigned_workouts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.assigned_workouts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    member_id uuid NOT NULL,
    template_id uuid,
    assigned_by uuid,
    title text NOT NULL,
    description text,
    level text DEFAULT 'Orta'::text NOT NULL,
    category text DEFAULT 'Kuvvet'::text NOT NULL,
    start_date date DEFAULT CURRENT_DATE NOT NULL,
    end_date date,
    day_of_week integer,
    status text DEFAULT 'active'::text NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT assigned_workouts_day_of_week_check CHECK (((day_of_week IS NULL) OR ((day_of_week >= 0) AND (day_of_week <= 6)))),
    CONSTRAINT assigned_workouts_status_check CHECK ((status = ANY (ARRAY['active'::text, 'completed'::text, 'cancelled'::text])))
);


--
-- Name: TABLE assigned_workouts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.assigned_workouts IS 'Antrenör tarafından üyeye atanan kişiselleştirilmiş antrenman programları. Şablon (workouts) tablosundan deep copy yapılarak oluşturulur.';


--
-- Name: COLUMN assigned_workouts.day_of_week; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.assigned_workouts.day_of_week IS 'Haftalık plan genişlemesi için rezerve. 0=Pazartesi, 6=Pazar. NULL ise tekli atama.';


--
-- Name: automation_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.automation_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_id uuid NOT NULL,
    user_id uuid NOT NULL,
    entity_id text DEFAULT 'GLOBAL'::text NOT NULL,
    triggered_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: automation_rules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.automation_rules (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    trigger_type text NOT NULL,
    conditions jsonb DEFAULT '{}'::jsonb NOT NULL,
    action_template_id uuid,
    action_route text,
    target_audience_logic jsonb DEFAULT '{"audience": "all"}'::jsonb NOT NULL,
    last_run_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    last_run_notif_count integer DEFAULT 0 NOT NULL,
    last_24h_notif_count integer DEFAULT 0 NOT NULL,
    CONSTRAINT automation_rules_trigger_check CHECK ((trigger_type = ANY (ARRAY['event_reminder'::text, 'inactivity_alert'::text, 'birthday_wish'::text, 'pending_workout'::text, 'event_started'::text])))
);


--
-- Name: badges; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.badges (
    id text NOT NULL,
    display_name text NOT NULL,
    description text NOT NULL,
    icon_name text NOT NULL,
    category text NOT NULL,
    rarity text DEFAULT 'common'::text NOT NULL,
    condition_type text NOT NULL,
    condition_value jsonb DEFAULT '{}'::jsonb NOT NULL,
    points_reward integer DEFAULT 0 NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    is_repeatable boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT badges_category_check CHECK ((category = ANY (ARRAY['time'::text, 'streak'::text, 'milestone'::text, 'league'::text, 'social'::text, 'special'::text, 'season'::text]))),
    CONSTRAINT badges_rarity_check CHECK ((rarity = ANY (ARRAY['common'::text, 'rare'::text, 'epic'::text, 'legendary'::text])))
);


--
-- Name: TABLE badges; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.badges IS 'Rozet tanımları — 25+ rozet. Condition_type badge engine tarafından yorumlanır.';


--
-- Name: beta_feedbacks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.beta_feedbacks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    message text NOT NULL,
    screenshot_path text,
    status text DEFAULT 'new'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT beta_feedbacks_status_check CHECK ((status = ANY (ARRAY['new'::text, 'in_progress'::text, 'resolved'::text, 'wont_fix'::text, 'duplicate'::text])))
);


--
-- Name: community_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    description text,
    event_date timestamp with time zone NOT NULL,
    location text,
    max_capacity integer,
    current_attendees integer DEFAULT 0 NOT NULL,
    image_url text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    location_url text,
    duration_minutes integer DEFAULT 60 NOT NULL
);


--
-- Name: daily_user_metrics; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.daily_user_metrics (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    metric_date date NOT NULL,
    workout_minutes integer DEFAULT 0 NOT NULL,
    workout_goal integer DEFAULT 60 NOT NULL,
    calories_burned integer DEFAULT 0 NOT NULL,
    calories_goal integer DEFAULT 500 NOT NULL,
    water_liters numeric(4,2) DEFAULT 0.0 NOT NULL,
    water_goal numeric(4,2) DEFAULT 3.0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: device_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.device_tokens (
    token text NOT NULL,
    user_id uuid,
    platform text NOT NULL,
    last_active_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT device_tokens_platform_check CHECK ((platform = ANY (ARRAY['ios'::text, 'android'::text])))
);


--
-- Name: TABLE device_tokens; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.device_tokens IS 'FCM cihaz token''ları — hem üyeler hem ziyaretçiler (anonim) için';


--
-- Name: COLUMN device_tokens.token; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.device_tokens.token IS 'FCM device token (benzersiz, PK)';


--
-- Name: COLUMN device_tokens.user_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.device_tokens.user_id IS 'Üye ise profiles.id, ziyaretçi ise NULL';


--
-- Name: COLUMN device_tokens.platform; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.device_tokens.platform IS 'Cihaz platformu: ios veya android';


--
-- Name: COLUMN device_tokens.last_active_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.device_tokens.last_active_at IS 'Token''ın son aktif/güncelleme zamanı';


--
-- Name: effort_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.effort_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    source_type text NOT NULL,
    source_id uuid,
    effort_source text DEFAULT 'formula'::text NOT NULL,
    effort_value numeric(10,2) DEFAULT 0 NOT NULL,
    raw_data jsonb,
    week_key text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT effort_logs_effort_source_check CHECK ((effort_source = ANY (ARRAY['formula'::text, 'apple_health'::text, 'manual'::text]))),
    CONSTRAINT effort_logs_source_type_check CHECK ((source_type = ANY (ARRAY['workout'::text, 'timer'::text, 'water'::text, 'measurement'::text, 'streak'::text, 'apple_health'::text])))
);


--
-- Name: TABLE effort_logs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.effort_logs IS 'Normalize edilmiş efor kayıtları. Apple Health geçişine hazır effort_source ayrımı.';


--
-- Name: equipment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.equipment (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    image_url text,
    name_tr text,
    show_turkish_name boolean DEFAULT false NOT NULL
);


--
-- Name: TABLE equipment; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.equipment IS 'Ekipman kataloğu. Cockpit + butonu ile dinamik büyür.';


--
-- Name: exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercises (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    target text NOT NULL,
    secondary_muscles text[] DEFAULT '{}'::text[],
    equipment text NOT NULL,
    exercise_type text DEFAULT 'Kuvvet'::text,
    instructions_tr text[] DEFAULT '{}'::text[],
    instructions_en text[] DEFAULT '{}'::text[],
    thumbnail_url text,
    gif_url text,
    alternative_ids uuid[] DEFAULT '{}'::uuid[],
    is_published boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: equipment_with_counts; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.equipment_with_counts WITH (security_invoker='true') AS
 SELECT e.id,
    e.name,
    e.name_tr,
    e.image_url,
    e.show_turkish_name,
    e.created_at,
    (count(ex.id))::integer AS exercise_count
   FROM (public.equipment e
     LEFT JOIN public.exercises ex ON (((ex.equipment = e.name) AND (ex.is_published = true))))
  GROUP BY e.id, e.name, e.name_tr, e.image_url, e.show_turkish_name, e.created_at
  ORDER BY e.name;


--
-- Name: event_participants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: exercise_effort_config; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercise_effort_config (
    id integer NOT NULL,
    match_type text NOT NULL,
    match_value text,
    base_virtual_weight numeric(5,1) DEFAULT 0 NOT NULL,
    effort_multiplier numeric(3,2) DEFAULT 1.00 NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT exercise_effort_config_match_type_check CHECK ((match_type = ANY (ARRAY['exercise'::text, 'category'::text, 'equipment'::text, 'default'::text])))
);


--
-- Name: TABLE exercise_effort_config; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.exercise_effort_config IS 'Egzersiz efor katsayıları — core exercises tablosuna dokunmadan JOIN ile kullanılır.';


--
-- Name: exercise_effort_config_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.exercise_effort_config_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: exercise_effort_config_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.exercise_effort_config_id_seq OWNED BY public.exercise_effort_config.id;


--
-- Name: exercise_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.exercise_reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    exercise_id uuid NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    admin_notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT chk_exercise_reports_status CHECK ((status = ANY (ARRAY['pending'::text, 'in_progress'::text, 'resolved'::text, 'rejected'::text])))
);


--
-- Name: TABLE exercise_reports; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.exercise_reports IS 'Just One+ Egzersiz Hata Bildirimleri: Kullanıcıların egzersizlerdeki hataları raporlaması için insert-only tablo.';


--
-- Name: exercise_reports_with_user; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.exercise_reports_with_user WITH (security_invoker='true') AS
 SELECT r.id,
    r.user_id,
    r.exercise_id,
    r.message,
    r.status,
    r.admin_notes,
    r.created_at,
    COALESCE(TRIM(BOTH FROM concat(p.first_name, ' ', p.last_name)), 'Bilinmeyen Kullanıcı'::text) AS user_full_name
   FROM (public.exercise_reports r
     LEFT JOIN public.profiles p ON ((r.user_id = p.id)));


--
-- Name: featured_contents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.featured_contents (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    title text NOT NULL,
    content_type text NOT NULL,
    thumbnail_url text NOT NULL,
    duration_text text NOT NULL,
    target_id uuid,
    external_url text,
    is_active boolean DEFAULT true NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    content text,
    image_url text,
    CONSTRAINT chk_external_url_required CHECK (((content_type <> 'external_link'::text) OR (external_url IS NOT NULL))),
    CONSTRAINT featured_contents_content_type_check CHECK ((content_type = ANY (ARRAY['article'::text, 'workout'::text, 'external_link'::text])))
);


--
-- Name: TABLE featured_contents; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.featured_contents IS 'Just One+ Öne Çıkanlar: Ana sayfadaki yatay kaydırılabilir içerik kartları. content ve image_url kolonları makale HTML gövdesi ve kapak görseli için eklendi.';


--
-- Name: COLUMN featured_contents.content; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.featured_contents.content IS 'Rich Text Editor çıktısı — HTML string. Sadece article türü için kullanılır.';


--
-- Name: COLUMN featured_contents.image_url; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.featured_contents.image_url IS 'Makale kapak görseli URL — thumbnail_url''dan bağımsız, detay ekranında kullanılır.';


--
-- Name: league_cohorts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.league_cohorts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    league_id smallint NOT NULL,
    season_id integer,
    week_key text NOT NULL,
    cohort_index smallint DEFAULT 1 NOT NULL,
    member_count smallint DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: league_memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.league_memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    league_id smallint NOT NULL,
    season_id integer,
    week_key text NOT NULL,
    joined_at timestamp with time zone DEFAULT now() NOT NULL,
    final_rank smallint,
    final_score numeric(10,2),
    promoted boolean DEFAULT false,
    relegated boolean DEFAULT false,
    cohort_id uuid
);


--
-- Name: TABLE league_memberships; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.league_memberships IS 'Kullanıcının hafta bazlı lig ve cohort ataması. Terfi/düşme sonuçları da burada tutulur.';


--
-- Name: leagues; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.leagues (
    id smallint NOT NULL,
    name text NOT NULL,
    display_name text NOT NULL,
    tier smallint NOT NULL,
    color_hex text NOT NULL,
    icon_name text NOT NULL,
    promote_top smallint DEFAULT 10 NOT NULL,
    relegate_bottom smallint DEFAULT 10 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    max_capacity integer
);


--
-- Name: TABLE leagues; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.leagues IS 'Statik lig tanımları — 4 lig: Momentum, Katalizör, Elit, Zirve.';


--
-- Name: legal_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.legal_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    document_type text NOT NULL,
    title text NOT NULL,
    content text NOT NULL,
    version text DEFAULT '1.0'::text NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: muscle_aliases; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.muscle_aliases (
    id integer NOT NULL,
    raw_key text NOT NULL,
    resolved_key text NOT NULL,
    anatomical_name text NOT NULL,
    turkish_name text NOT NULL,
    engagement_primary integer DEFAULT 30,
    engagement_secondary integer DEFAULT 10
);


--
-- Name: TABLE muscle_aliases; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.muscle_aliases IS 'Kas grubu key → Türkçe ad çeviri tablosu. Cockpit + butonu ile büyür.';


--
-- Name: muscle_aliases_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.muscle_aliases_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: muscle_aliases_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.muscle_aliases_id_seq OWNED BY public.muscle_aliases.id;


--
-- Name: notification_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_batches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    message text NOT NULL,
    type text DEFAULT 'system'::text NOT NULL,
    action_route text,
    target_audience text DEFAULT 'all'::text NOT NULL,
    specific_user_id uuid,
    sent_by text DEFAULT 'admin'::text NOT NULL,
    total_recipients integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    scheduled_at timestamp with time zone,
    status text DEFAULT 'pending'::text NOT NULL,
    rule_id uuid,
    CONSTRAINT batches_audience_check CHECK ((target_audience = ANY (ARRAY['all'::text, 'active'::text, 'digital'::text, 'club'::text, 'specific'::text, 'birthday'::text, 'inactive_7d'::text, 'event_participants'::text, 'all_devices'::text, 'guests_only'::text]))),
    CONSTRAINT batches_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'processing'::text, 'sent'::text, 'cancelled'::text]))),
    CONSTRAINT batches_type_check CHECK ((type = ANY (ARRAY['system'::text, 'workout'::text, 'achievement'::text, 'content'::text, 'social'::text, 'reminder'::text])))
);


--
-- Name: notification_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_templates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    title_template text NOT NULL,
    message_template text NOT NULL,
    category text DEFAULT 'event'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    title text NOT NULL,
    message text NOT NULL,
    type text DEFAULT 'system'::text NOT NULL,
    action_route text,
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    batch_id uuid,
    deleted_at timestamp with time zone,
    CONSTRAINT notifications_type_check CHECK ((type = ANY (ARRAY['system'::text, 'workout'::text, 'achievement'::text, 'content'::text, 'social'::text, 'reminder'::text])))
);


--
-- Name: TABLE notifications; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notifications IS 'Kullanıcı bildirimleri — Athletic Luxury Notification Center';


--
-- Name: COLUMN notifications.type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.type IS 'system | workout | achievement | content | social | reminder';


--
-- Name: COLUMN notifications.action_route; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.action_route IS 'GoRouter deep link yolu (ör: /assigned-workouts)';


--
-- Name: COLUMN notifications.deleted_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.notifications.deleted_at IS 'Soft-delete timestamp. NULL = aktif bildirim. Dolu = kullanıcı tarafından silinmiş.';


--
-- Name: public_profiles; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.public_profiles WITH (security_invoker='true') AS
 SELECT id,
    first_name,
    last_name,
    avatar_url,
    is_privacy_enabled,
    role,
    is_active,
    created_at
   FROM public.profiles;


--
-- Name: rpc_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rpc_rate_limits (
    ip_address text NOT NULL,
    endpoint text NOT NULL,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    request_count integer DEFAULT 1 NOT NULL
);


--
-- Name: seasons; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.seasons (
    id integer NOT NULL,
    season_number smallint NOT NULL,
    start_week_key text NOT NULL,
    end_week_key text,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    ended_at timestamp with time zone,
    is_active boolean DEFAULT true NOT NULL,
    weeks_elapsed smallint DEFAULT 0 NOT NULL,
    start_week text GENERATED ALWAYS AS (start_week_key) STORED
);


--
-- Name: TABLE seasons; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.seasons IS 'Sezon takibi — her 12 haftada sıfırlama. Zirve şampiyonlarına kalıcı nişan.';


--
-- Name: seasons_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.seasons_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: seasons_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.seasons_id_seq OWNED BY public.seasons.id;


--
-- Name: user_badges; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_badges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    badge_id text NOT NULL,
    earned_at timestamp with time zone DEFAULT now() NOT NULL,
    week_key text,
    season_id integer,
    metadata jsonb
);


--
-- Name: TABLE user_badges; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.user_badges IS 'Kullanıcı rozet kazanımları. Sezon rozetleri season_id ile tekrarlanabilir.';


--
-- Name: user_favorite_exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_favorite_exercises (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    exercise_id text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: user_favorite_workouts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_favorite_workouts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    workout_id text NOT NULL,
    workout_source text NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: user_measurements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_measurements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    measured_at timestamp with time zone DEFAULT now() NOT NULL,
    height_cm numeric(5,1),
    weight_kg numeric(5,1) NOT NULL,
    neck_cm numeric(5,1),
    chest_cm numeric(5,1),
    shoulder_cm numeric(5,1),
    waist_cm numeric(5,1),
    hip_cm numeric(5,1),
    right_arm_cm numeric(5,1),
    left_arm_cm numeric(5,1),
    right_wrist_cm numeric(5,1),
    left_wrist_cm numeric(5,1),
    right_thigh_cm numeric(5,1),
    left_thigh_cm numeric(5,1),
    right_calf_cm numeric(5,1),
    left_calf_cm numeric(5,1),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: weekly_scores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.weekly_scores (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    week_key text NOT NULL,
    total_score numeric(10,2) DEFAULT 0 NOT NULL,
    breakdown jsonb DEFAULT '{"decay": 0, "timer": 0, "water": 0, "streak": 0, "workout": 0, "measurement": 0}'::jsonb NOT NULL,
    decay_applied numeric(10,2) DEFAULT 0 NOT NULL,
    last_activity timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE weekly_scores; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.weekly_scores IS 'Haftalık materialized skor tablosu. Liderlik sıralaması bu tablodan O(1) okunur.';


--
-- Name: user_performance_history; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.user_performance_history WITH (security_invoker='true') AS
 SELECT m.id AS membership_id,
    m.user_id,
    m.week_key,
    m.season_id,
    s.season_number,
    s.start_week_key,
    s.start_week_key AS start_week,
        CASE
            WHEN ((s.start_week_key IS NOT NULL) AND (m.week_key >= s.start_week_key)) THEN (((split_part(m.week_key, '-W'::text, 2))::integer - (split_part(s.start_week_key, '-W'::text, 2))::integer) + 1)
            ELSE (split_part(m.week_key, '-W'::text, 2))::integer
        END AS week_number,
    COALESCE(m.final_score, ws.total_score, (0)::numeric) AS score,
    COALESCE(m.final_score, ws.total_score, (0)::numeric) AS final_score,
    COALESCE(ws.total_score, m.final_score, (0)::numeric) AS total_score,
    m.final_rank AS rank,
    m.final_rank,
    m.league_id,
    l.name AS league_name,
    l.display_name,
    l.tier,
    l.color_hex,
    l.icon_name,
    COALESCE(m.promoted, false) AS promoted,
    COALESCE(m.relegated, false) AS relegated,
    ws.breakdown,
    ws.decay_applied,
    m.joined_at
   FROM (((public.league_memberships m
     JOIN public.leagues l ON ((l.id = m.league_id)))
     LEFT JOIN public.seasons s ON ((s.id = m.season_id)))
     LEFT JOIN public.weekly_scores ws ON (((ws.user_id = m.user_id) AND (ws.week_key = m.week_key))));


--
-- Name: user_quotas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_quotas (
    user_id uuid NOT NULL,
    last_water_reward_date date,
    last_measurement_reward_date date,
    last_workout_at timestamp with time zone,
    workouts_today_count smallint DEFAULT 0 NOT NULL,
    workouts_today_date date,
    last_effort_at timestamp with time zone,
    consecutive_idle_days smallint DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE user_quotas; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.user_quotas IS 'Anti-cheat kota takibi — su, ölçüm, antrenman limitleri ve decay takibi.';


--
-- Name: user_stats; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_stats (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    height_cm numeric(5,1) DEFAULT 170.0,
    weight_kg numeric(5,1) DEFAULT 70.0,
    fitness_level text DEFAULT 'beginner'::text,
    primary_goal text[] DEFAULT ARRAY['general_fitness'::text],
    days_per_week integer DEFAULT 3,
    equipment text[] DEFAULT ARRAY['gym'::text],
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    water_target_ml integer DEFAULT 3000 NOT NULL,
    workout_target_minutes integer DEFAULT 60 NOT NULL,
    calorie_target_kcal integer DEFAULT 500 NOT NULL,
    target_weight_kg numeric(5,2) DEFAULT NULL::numeric,
    CONSTRAINT user_stats_days_per_week_check CHECK (((days_per_week >= 1) AND (days_per_week <= 7))),
    CONSTRAINT user_stats_fitness_level_check CHECK ((fitness_level = ANY (ARRAY['beginner'::text, 'intermediate'::text, 'advanced'::text, 'elite'::text])))
);


--
-- Name: user_workout_exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_workout_exercises (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    workout_id uuid NOT NULL,
    exercise_id uuid,
    item_type text DEFAULT 'exercise'::text NOT NULL,
    sets integer DEFAULT 3,
    reps integer DEFAULT 12,
    weight_kg double precision DEFAULT 0,
    rest_seconds integer DEFAULT 30,
    order_index integer DEFAULT 0,
    entry_type integer DEFAULT 0,
    primary_value integer DEFAULT 12
);


--
-- Name: user_workouts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_workouts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    workout_type integer DEFAULT 0,
    level text DEFAULT 'Başlangıç'::text,
    target_area text[] DEFAULT '{}'::text[],
    goal text DEFAULT 'Kilo Vermek'::text,
    category text DEFAULT 'Kuvvet'::text,
    duration_minutes integer DEFAULT 10,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: water_consumption_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.water_consumption_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    amount_ml integer NOT NULL,
    label text DEFAULT 'Bardak'::text NOT NULL,
    consumed_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT water_consumption_logs_amount_ml_check CHECK ((amount_ml > 0))
);


--
-- Name: workout_exercises; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.workout_exercises (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    workout_id uuid NOT NULL,
    exercise_id uuid,
    sets integer DEFAULT 3 NOT NULL,
    reps text DEFAULT '12'::text NOT NULL,
    rest_seconds integer DEFAULT 60 NOT NULL,
    order_index integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    item_type text DEFAULT 'exercise'::text NOT NULL,
    CONSTRAINT workout_exercises_item_type_check CHECK ((item_type = ANY (ARRAY['exercise'::text, 'rest'::text])))
);


--
-- Name: TABLE workout_exercises; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.workout_exercises IS 'Just One+ Köprü Tablo: Antrenman programlarına bağlanan egzersizler (set, tekrar, dinlenme ve sıra bilgisiyle).';


--
-- Name: COLUMN workout_exercises.item_type; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.workout_exercises.item_type IS 'exercise: normal egzersiz satırı, rest: bağımsız dinlenme bloğu (exercise_id NULL olur)';


--
-- Name: workouts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.workouts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    title text NOT NULL,
    description text,
    thumbnail_url text,
    level text DEFAULT 'Orta'::text NOT NULL,
    target_muscle_group text DEFAULT 'Tam Vücut'::text NOT NULL,
    goal text DEFAULT 'Genel Fitness'::text NOT NULL,
    category text DEFAULT 'Kuvvet'::text NOT NULL,
    duration_minutes integer DEFAULT 30 NOT NULL,
    is_top_10 boolean DEFAULT false NOT NULL,
    top_10_order integer,
    is_published boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    is_workout_of_the_day boolean DEFAULT false NOT NULL,
    CONSTRAINT workouts_category_check CHECK ((category = ANY (ARRAY['Kuvvet'::text, 'Kardiyo'::text, 'Esneklik'::text, 'HIIT'::text, 'Fonksiyonel'::text]))),
    CONSTRAINT workouts_level_check CHECK ((level = ANY (ARRAY['Başlangıç'::text, 'Orta'::text, 'İleri'::text])))
);


--
-- Name: TABLE workouts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.workouts IS 'Just One+ Antrenman Kütüphanesi: Hazır antrenman programları ve Top 10 vitrini.';


--
-- Name: COLUMN workouts.is_workout_of_the_day; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.workouts.is_workout_of_the_day IS 'Günün antrenmanı olarak seçilen tek kayıt true olur.';


--
-- Name: exercise_effort_config id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_effort_config ALTER COLUMN id SET DEFAULT nextval('public.exercise_effort_config_id_seq'::regclass);


--
-- Name: muscle_aliases id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.muscle_aliases ALTER COLUMN id SET DEFAULT nextval('public.muscle_aliases_id_seq'::regclass);


--
-- Name: seasons id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seasons ALTER COLUMN id SET DEFAULT nextval('public.seasons_id_seq'::regclass);


--
-- Name: _email_check_rate_limits _email_check_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._email_check_rate_limits
    ADD CONSTRAINT _email_check_rate_limits_pkey PRIMARY KEY (client_ip, window_start);


--
-- Name: app_crash_logs app_crash_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_crash_logs
    ADD CONSTRAINT app_crash_logs_pkey PRIMARY KEY (id);


--
-- Name: app_settings app_settings_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_settings
    ADD CONSTRAINT app_settings_key_key UNIQUE (key);


--
-- Name: app_settings app_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_settings
    ADD CONSTRAINT app_settings_pkey PRIMARY KEY (id);


--
-- Name: assigned_workout_exercises assigned_workout_exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workout_exercises
    ADD CONSTRAINT assigned_workout_exercises_pkey PRIMARY KEY (id);


--
-- Name: assigned_workouts assigned_workouts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workouts
    ADD CONSTRAINT assigned_workouts_pkey PRIMARY KEY (id);


--
-- Name: automation_logs automation_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.automation_logs
    ADD CONSTRAINT automation_logs_pkey PRIMARY KEY (id);


--
-- Name: automation_rules automation_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.automation_rules
    ADD CONSTRAINT automation_rules_pkey PRIMARY KEY (id);


--
-- Name: badges badges_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.badges
    ADD CONSTRAINT badges_pkey PRIMARY KEY (id);


--
-- Name: beta_feedbacks beta_feedbacks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.beta_feedbacks
    ADD CONSTRAINT beta_feedbacks_pkey PRIMARY KEY (id);


--
-- Name: community_events community_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_events
    ADD CONSTRAINT community_events_pkey PRIMARY KEY (id);


--
-- Name: daily_user_metrics daily_user_metrics_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.daily_user_metrics
    ADD CONSTRAINT daily_user_metrics_pkey PRIMARY KEY (id);


--
-- Name: device_tokens device_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.device_tokens
    ADD CONSTRAINT device_tokens_pkey PRIMARY KEY (token);


--
-- Name: effort_logs effort_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.effort_logs
    ADD CONSTRAINT effort_logs_pkey PRIMARY KEY (id);


--
-- Name: equipment equipment_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.equipment
    ADD CONSTRAINT equipment_name_key UNIQUE (name);


--
-- Name: equipment equipment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.equipment
    ADD CONSTRAINT equipment_pkey PRIMARY KEY (id);


--
-- Name: event_participants event_participants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_participants
    ADD CONSTRAINT event_participants_pkey PRIMARY KEY (id);


--
-- Name: exercise_effort_config exercise_effort_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_effort_config
    ADD CONSTRAINT exercise_effort_config_pkey PRIMARY KEY (id);


--
-- Name: exercise_reports exercise_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_reports
    ADD CONSTRAINT exercise_reports_pkey PRIMARY KEY (id);


--
-- Name: exercises exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercises
    ADD CONSTRAINT exercises_pkey PRIMARY KEY (id);


--
-- Name: featured_contents featured_contents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.featured_contents
    ADD CONSTRAINT featured_contents_pkey PRIMARY KEY (id);


--
-- Name: league_cohorts league_cohorts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_cohorts
    ADD CONSTRAINT league_cohorts_pkey PRIMARY KEY (id);


--
-- Name: league_memberships league_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT league_memberships_pkey PRIMARY KEY (id);


--
-- Name: leagues leagues_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leagues
    ADD CONSTRAINT leagues_name_key UNIQUE (name);


--
-- Name: leagues leagues_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leagues
    ADD CONSTRAINT leagues_pkey PRIMARY KEY (id);


--
-- Name: leagues leagues_tier_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leagues
    ADD CONSTRAINT leagues_tier_key UNIQUE (tier);


--
-- Name: legal_documents legal_documents_document_type_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legal_documents
    ADD CONSTRAINT legal_documents_document_type_key UNIQUE (document_type);


--
-- Name: legal_documents legal_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.legal_documents
    ADD CONSTRAINT legal_documents_pkey PRIMARY KEY (id);


--
-- Name: muscle_aliases muscle_aliases_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.muscle_aliases
    ADD CONSTRAINT muscle_aliases_pkey PRIMARY KEY (id);


--
-- Name: muscle_aliases muscle_aliases_raw_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.muscle_aliases
    ADD CONSTRAINT muscle_aliases_raw_key_key UNIQUE (raw_key);


--
-- Name: notification_batches notification_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_batches
    ADD CONSTRAINT notification_batches_pkey PRIMARY KEY (id);


--
-- Name: notification_templates notification_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_templates
    ADD CONSTRAINT notification_templates_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: profiles profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);


--
-- Name: rpc_rate_limits rpc_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rpc_rate_limits
    ADD CONSTRAINT rpc_rate_limits_pkey PRIMARY KEY (ip_address, endpoint);


--
-- Name: seasons seasons_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seasons
    ADD CONSTRAINT seasons_pkey PRIMARY KEY (id);


--
-- Name: timer_sessions timer_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.timer_sessions
    ADD CONSTRAINT timer_sessions_pkey PRIMARY KEY (id);


--
-- Name: user_stats unique_user_stats; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_stats
    ADD CONSTRAINT unique_user_stats UNIQUE (user_id);


--
-- Name: seasons uq_active_season; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seasons
    ADD CONSTRAINT uq_active_season EXCLUDE USING btree (is_active WITH =) WHERE ((is_active = true));


--
-- Name: assigned_workout_exercises uq_assigned_exercise_order; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workout_exercises
    ADD CONSTRAINT uq_assigned_exercise_order UNIQUE (assigned_workout_id, order_index);


--
-- Name: automation_rules uq_automation_rules_name; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.automation_rules
    ADD CONSTRAINT uq_automation_rules_name UNIQUE (name);


--
-- Name: league_cohorts uq_cohort; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_cohorts
    ADD CONSTRAINT uq_cohort UNIQUE (league_id, week_key, cohort_index);


--
-- Name: exercise_effort_config uq_effort_config; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_effort_config
    ADD CONSTRAINT uq_effort_config UNIQUE (match_type, match_value);


--
-- Name: effort_logs uq_effort_source; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.effort_logs
    ADD CONSTRAINT uq_effort_source UNIQUE (user_id, source_type, source_id);


--
-- Name: event_participants uq_event_participant; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_participants
    ADD CONSTRAINT uq_event_participant UNIQUE (event_id, user_id);


--
-- Name: league_memberships uq_league_memberships_user_week; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT uq_league_memberships_user_week UNIQUE (user_id, week_key);


--
-- Name: league_memberships uq_membership_week; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT uq_membership_week UNIQUE (user_id, week_key);


--
-- Name: notification_templates uq_notification_templates_title_category; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_templates
    ADD CONSTRAINT uq_notification_templates_title_category UNIQUE (title, category);


--
-- Name: seasons uq_season_number; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seasons
    ADD CONSTRAINT uq_season_number UNIQUE (season_number);


--
-- Name: user_badges uq_user_badge; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_badges
    ADD CONSTRAINT uq_user_badge UNIQUE (user_id, badge_id, season_id);


--
-- Name: daily_user_metrics uq_user_metric_date; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.daily_user_metrics
    ADD CONSTRAINT uq_user_metric_date UNIQUE (user_id, metric_date);


--
-- Name: weekly_scores uq_weekly_score; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weekly_scores
    ADD CONSTRAINT uq_weekly_score UNIQUE (user_id, week_key);


--
-- Name: weekly_scores uq_weekly_scores_user_week; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weekly_scores
    ADD CONSTRAINT uq_weekly_scores_user_week UNIQUE (user_id, week_key);


--
-- Name: workout_exercises uq_workout_exercise_order; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workout_exercises
    ADD CONSTRAINT uq_workout_exercise_order UNIQUE (workout_id, order_index);


--
-- Name: user_badges user_badges_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_badges
    ADD CONSTRAINT user_badges_pkey PRIMARY KEY (id);


--
-- Name: user_favorite_exercises user_favorite_exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_favorite_exercises
    ADD CONSTRAINT user_favorite_exercises_pkey PRIMARY KEY (id);


--
-- Name: user_favorite_exercises user_favorite_exercises_user_id_exercise_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_favorite_exercises
    ADD CONSTRAINT user_favorite_exercises_user_id_exercise_id_key UNIQUE (user_id, exercise_id);


--
-- Name: user_favorite_workouts user_favorite_workouts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_favorite_workouts
    ADD CONSTRAINT user_favorite_workouts_pkey PRIMARY KEY (id);


--
-- Name: user_favorite_workouts user_favorite_workouts_user_id_workout_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_favorite_workouts
    ADD CONSTRAINT user_favorite_workouts_user_id_workout_id_key UNIQUE (user_id, workout_id);


--
-- Name: user_measurements user_measurements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_measurements
    ADD CONSTRAINT user_measurements_pkey PRIMARY KEY (id);


--
-- Name: user_notification_preferences user_notification_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_notification_preferences
    ADD CONSTRAINT user_notification_preferences_pkey PRIMARY KEY (user_id);


--
-- Name: user_quotas user_quotas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_quotas
    ADD CONSTRAINT user_quotas_pkey PRIMARY KEY (user_id);


--
-- Name: user_stats user_stats_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_stats
    ADD CONSTRAINT user_stats_pkey PRIMARY KEY (id);


--
-- Name: user_workout_exercises user_workout_exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_workout_exercises
    ADD CONSTRAINT user_workout_exercises_pkey PRIMARY KEY (id);


--
-- Name: user_workouts user_workouts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_workouts
    ADD CONSTRAINT user_workouts_pkey PRIMARY KEY (id);


--
-- Name: water_consumption_logs water_consumption_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.water_consumption_logs
    ADD CONSTRAINT water_consumption_logs_pkey PRIMARY KEY (id);


--
-- Name: weekly_scores weekly_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weekly_scores
    ADD CONSTRAINT weekly_scores_pkey PRIMARY KEY (id);


--
-- Name: workout_exercises workout_exercises_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workout_exercises
    ADD CONSTRAINT workout_exercises_pkey PRIMARY KEY (id);


--
-- Name: workout_sessions workout_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workout_sessions
    ADD CONSTRAINT workout_sessions_pkey PRIMARY KEY (id);


--
-- Name: workouts workouts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workouts
    ADD CONSTRAINT workouts_pkey PRIMARY KEY (id);


--
-- Name: idx_app_settings_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_app_settings_key ON public.app_settings USING btree (key);


--
-- Name: idx_assigned_exercises_exercise; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_assigned_exercises_exercise ON public.assigned_workout_exercises USING btree (exercise_id);


--
-- Name: idx_assigned_exercises_workout; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_assigned_exercises_workout ON public.assigned_workout_exercises USING btree (assigned_workout_id, order_index);


--
-- Name: idx_assigned_workouts_member; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_assigned_workouts_member ON public.assigned_workouts USING btree (member_id, status, start_date DESC);


--
-- Name: idx_assigned_workouts_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_assigned_workouts_status ON public.assigned_workouts USING btree (status) WHERE (status = 'active'::text);


--
-- Name: idx_assigned_workouts_trainer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_assigned_workouts_trainer ON public.assigned_workouts USING btree (assigned_by, created_at DESC);


--
-- Name: idx_automation_logs_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_automation_logs_unique ON public.automation_logs USING btree (rule_id, user_id, entity_id);


--
-- Name: idx_automation_rules_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_automation_rules_active ON public.automation_rules USING btree (is_active) WHERE (is_active = true);


--
-- Name: idx_batches_pending_scheduled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_batches_pending_scheduled ON public.notification_batches USING btree (scheduled_at) WHERE ((status = 'pending'::text) AND (scheduled_at IS NOT NULL));


--
-- Name: idx_beta_feedbacks_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_beta_feedbacks_status ON public.beta_feedbacks USING btree (status);


--
-- Name: idx_beta_feedbacks_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_beta_feedbacks_user_id ON public.beta_feedbacks USING btree (user_id);


--
-- Name: idx_cohorts_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cohorts_active ON public.league_cohorts USING btree (is_active) WHERE (is_active = true);


--
-- Name: idx_cohorts_week; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cohorts_week ON public.league_cohorts USING btree (week_key, league_id);


--
-- Name: idx_community_events_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_community_events_active ON public.community_events USING btree (is_active) WHERE (is_active = true);


--
-- Name: idx_community_events_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_community_events_date ON public.community_events USING btree (event_date DESC);


--
-- Name: idx_crash_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_crash_logs_created_at ON public.app_crash_logs USING btree (created_at DESC);


--
-- Name: idx_crash_logs_os; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_crash_logs_os ON public.app_crash_logs USING btree (os_name, os_version);


--
-- Name: idx_crash_logs_route; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_crash_logs_route ON public.app_crash_logs USING btree (current_route);


--
-- Name: idx_crash_logs_severity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_crash_logs_severity ON public.app_crash_logs USING btree (severity);


--
-- Name: idx_crash_logs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_crash_logs_user_id ON public.app_crash_logs USING btree (user_id);


--
-- Name: idx_daily_metrics_date_desc; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_daily_metrics_date_desc ON public.daily_user_metrics USING btree (user_id, metric_date DESC);


--
-- Name: idx_daily_metrics_user_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_daily_metrics_user_date ON public.daily_user_metrics USING btree (user_id, metric_date);


--
-- Name: idx_device_tokens_guests; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_device_tokens_guests ON public.device_tokens USING btree (token) WHERE (user_id IS NULL);


--
-- Name: idx_device_tokens_platform; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_device_tokens_platform ON public.device_tokens USING btree (platform);


--
-- Name: idx_device_tokens_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_device_tokens_user_id ON public.device_tokens USING btree (user_id);


--
-- Name: idx_effort_user_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_effort_user_created ON public.effort_logs USING btree (user_id, created_at DESC);


--
-- Name: idx_effort_user_week; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_effort_user_week ON public.effort_logs USING btree (user_id, week_key);


--
-- Name: idx_effort_week_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_effort_week_key ON public.effort_logs USING btree (week_key);


--
-- Name: idx_event_participants_event; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_participants_event ON public.event_participants USING btree (event_id);


--
-- Name: idx_event_participants_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_participants_user ON public.event_participants USING btree (user_id);


--
-- Name: idx_exercise_reports_exercise_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_exercise_reports_exercise_id ON public.exercise_reports USING btree (exercise_id);


--
-- Name: idx_exercise_reports_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_exercise_reports_status ON public.exercise_reports USING btree (status);


--
-- Name: idx_exercises_equipment; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_exercises_equipment ON public.exercises USING btree (equipment);


--
-- Name: idx_exercises_is_published; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_exercises_is_published ON public.exercises USING btree (is_published);


--
-- Name: idx_exercises_target; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_exercises_target ON public.exercises USING btree (target);


--
-- Name: idx_featured_contents_active_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_featured_contents_active_order ON public.featured_contents USING btree (is_active, order_index);


--
-- Name: idx_membership_cohort; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_membership_cohort ON public.league_memberships USING btree (cohort_id);


--
-- Name: idx_membership_league_week; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_membership_league_week ON public.league_memberships USING btree (league_id, week_key);


--
-- Name: idx_membership_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_membership_user ON public.league_memberships USING btree (user_id, week_key DESC);


--
-- Name: idx_notification_batches_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_batches_created ON public.notification_batches USING btree (created_at DESC);


--
-- Name: idx_notification_batches_rule_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_batches_rule_id ON public.notification_batches USING btree (rule_id) WHERE (rule_id IS NOT NULL);


--
-- Name: idx_notifications_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_batch_id ON public.notifications USING btree (batch_id) WHERE (batch_id IS NOT NULL);


--
-- Name: idx_notifications_user_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_active ON public.notifications USING btree (user_id, created_at DESC) WHERE (deleted_at IS NULL);


--
-- Name: idx_notifications_user_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_created ON public.notifications USING btree (user_id, created_at DESC);


--
-- Name: idx_notifications_user_unread; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_unread ON public.notifications USING btree (user_id) WHERE ((is_read = false) AND (deleted_at IS NULL));


--
-- Name: idx_profiles_is_beta_tester; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_is_beta_tester ON public.profiles USING btree (is_beta_tester) WHERE (is_beta_tester = true);


--
-- Name: idx_profiles_role; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_role ON public.profiles USING btree (role);


--
-- Name: idx_seasons_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_seasons_active ON public.seasons USING btree (is_active) WHERE (is_active = true);


--
-- Name: idx_timer_sessions_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_timer_sessions_created ON public.timer_sessions USING btree (user_id, created_at DESC);


--
-- Name: idx_timer_sessions_metric_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_timer_sessions_metric_date ON public.timer_sessions USING btree (user_id, metric_date DESC);


--
-- Name: idx_timer_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_timer_sessions_user_id ON public.timer_sessions USING btree (user_id);


--
-- Name: idx_timer_sessions_user_module; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_timer_sessions_user_module ON public.timer_sessions USING btree (user_id, module_type);


--
-- Name: idx_um_user_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_um_user_date ON public.user_measurements USING btree (user_id, measured_at DESC);


--
-- Name: idx_unique_daily_report; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_unique_daily_report ON public.exercise_reports USING btree (user_id, exercise_id, public.to_utc_date(created_at));


--
-- Name: idx_user_badges_badge; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_badges_badge ON public.user_badges USING btree (badge_id);


--
-- Name: idx_user_badges_earned; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_badges_earned ON public.user_badges USING btree (user_id, earned_at DESC);


--
-- Name: idx_user_badges_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_badges_user ON public.user_badges USING btree (user_id);


--
-- Name: idx_user_fav_exercises_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_fav_exercises_user_id ON public.user_favorite_exercises USING btree (user_id);


--
-- Name: idx_user_fav_workouts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_fav_workouts_user_id ON public.user_favorite_workouts USING btree (user_id);


--
-- Name: idx_user_stats_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_stats_user_id ON public.user_stats USING btree (user_id);


--
-- Name: idx_user_workout_exercises_workout_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_workout_exercises_workout_id ON public.user_workout_exercises USING btree (workout_id, order_index);


--
-- Name: idx_user_workouts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_workouts_user_id ON public.user_workouts USING btree (user_id);


--
-- Name: idx_wcl_user_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wcl_user_date ON public.water_consumption_logs USING btree (user_id, consumed_at DESC);


--
-- Name: idx_wcl_user_day; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wcl_user_day ON public.water_consumption_logs USING btree (user_id, (((consumed_at AT TIME ZONE 'Europe/Istanbul'::text))::date));


--
-- Name: idx_weekly_scores_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_weekly_scores_user ON public.weekly_scores USING btree (user_id, week_key DESC);


--
-- Name: idx_weekly_scores_week; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_weekly_scores_week ON public.weekly_scores USING btree (week_key, total_score DESC);


--
-- Name: idx_workout_exercises_exercise; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_workout_exercises_exercise ON public.workout_exercises USING btree (exercise_id);


--
-- Name: idx_workout_exercises_workout; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_workout_exercises_workout ON public.workout_exercises USING btree (workout_id, order_index);


--
-- Name: idx_workouts_published; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_workouts_published ON public.workouts USING btree (is_published, created_at DESC);


--
-- Name: idx_workouts_top10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_workouts_top10 ON public.workouts USING btree (is_top_10, top_10_order) WHERE (is_top_10 = true);


--
-- Name: idx_ws_metric_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ws_metric_date ON public.workout_sessions USING btree (user_id, metric_date);


--
-- Name: idx_ws_target_muscles; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ws_target_muscles ON public.workout_sessions USING gin (target_muscles);


--
-- Name: idx_ws_user_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ws_user_date ON public.workout_sessions USING btree (user_id, completed_at DESC);


--
-- Name: idx_ws_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ws_user_id ON public.workout_sessions USING btree (user_id);


--
-- Name: idx_ws_user_source; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ws_user_source ON public.workout_sessions USING btree (user_id, source_type);


--
-- Name: notifications Send Push Notification; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER "Send Push Notification" AFTER INSERT ON public.notifications FOR EACH ROW EXECUTE FUNCTION supabase_functions.http_request('https://eiyzikxyrfxgfxddbspn.supabase.co/functions/v1/send-push', 'POST', '{"Content-type":"application/json","Authorization":"Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVpeXppa3h5cmZ4Z2Z4ZGRic3BuIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3NzAyODM3NiwiZXhwIjoyMDkyNjA0Mzc2fQ.mgJimjFj1KzNggvJr9OOB8H8DHpwxOvSY7uORvQwSm4"}', '{}', '5000');


--
-- Name: event_participants on_participant_change; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER on_participant_change AFTER INSERT OR DELETE ON public.event_participants FOR EACH ROW EXECUTE FUNCTION public.update_event_attendee_count();


--
-- Name: assigned_workouts trg_assigned_workouts_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_assigned_workouts_updated_at BEFORE UPDATE ON public.assigned_workouts FOR EACH ROW EXECUTE FUNCTION public.update_assigned_workouts_updated_at();


--
-- Name: daily_user_metrics trg_daily_metrics_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_daily_metrics_updated_at BEFORE UPDATE ON public.daily_user_metrics FOR EACH ROW EXECUTE FUNCTION public.update_daily_metrics_updated_at();


--
-- Name: timer_sessions trg_effort_on_timer; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_effort_on_timer AFTER INSERT ON public.timer_sessions FOR EACH ROW EXECUTE FUNCTION public.trg_effort_on_timer();


--
-- Name: workout_sessions trg_effort_on_workout; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_effort_on_workout AFTER INSERT ON public.workout_sessions FOR EACH ROW EXECUTE FUNCTION public.trg_effort_on_workout();


--
-- Name: featured_contents trg_featured_contents_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_featured_contents_updated_at BEFORE UPDATE ON public.featured_contents FOR EACH ROW EXECUTE FUNCTION public.update_featured_contents_updated_at();


--
-- Name: legal_documents trg_legal_documents_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_legal_documents_updated_at BEFORE UPDATE ON public.legal_documents FOR EACH ROW EXECUTE FUNCTION public.update_legal_documents_updated_at();


--
-- Name: user_measurements trg_measurement_effort_check; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_measurement_effort_check AFTER INSERT ON public.user_measurements FOR EACH ROW EXECUTE FUNCTION public.trg_measurement_effort_check();


--
-- Name: profiles trg_prevent_profile_role_escalation; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_prevent_profile_role_escalation BEFORE INSERT OR UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.prevent_profile_role_escalation();


--
-- Name: app_crash_logs trg_protect_crash_logs; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_protect_crash_logs BEFORE INSERT ON public.app_crash_logs FOR EACH ROW EXECUTE FUNCTION public.trg_protect_crash_logs();


--
-- Name: workout_sessions trg_secure_workout_metrics; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_secure_workout_metrics BEFORE INSERT ON public.workout_sessions FOR EACH ROW EXECUTE FUNCTION public.trg_secure_workout_metrics();


--
-- Name: timer_sessions trg_timer_sync_daily_metrics; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_timer_sync_daily_metrics AFTER INSERT OR DELETE ON public.timer_sessions FOR EACH ROW EXECUTE FUNCTION public.trg_timer_sync_fn();


--
-- Name: water_consumption_logs trg_water_effort_check; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_water_effort_check AFTER INSERT ON public.water_consumption_logs FOR EACH ROW EXECUTE FUNCTION public.trg_water_effort_check();


--
-- Name: water_consumption_logs trg_water_sync_daily_metrics; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_water_sync_daily_metrics AFTER INSERT OR DELETE ON public.water_consumption_logs FOR EACH ROW EXECUTE FUNCTION public.sync_water_to_daily_metrics();


--
-- Name: workout_sessions trg_workout_sync_daily_metrics; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_workout_sync_daily_metrics AFTER INSERT OR DELETE ON public.workout_sessions FOR EACH ROW EXECUTE FUNCTION public.trg_workout_sync_fn();


--
-- Name: workouts trg_workouts_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_workouts_updated_at BEFORE UPDATE ON public.workouts FOR EACH ROW EXECUTE FUNCTION public.update_workouts_updated_at();


--
-- Name: exercise_effort_config update_effort_config_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_effort_config_updated_at BEFORE UPDATE ON public.exercise_effort_config FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: profiles update_profiles_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_quotas update_user_quotas_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_user_quotas_updated_at BEFORE UPDATE ON public.user_quotas FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: user_stats update_user_stats_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_user_stats_updated_at BEFORE UPDATE ON public.user_stats FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: weekly_scores update_weekly_scores_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_weekly_scores_updated_at BEFORE UPDATE ON public.weekly_scores FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


--
-- Name: app_crash_logs app_crash_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_crash_logs
    ADD CONSTRAINT app_crash_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;


--
-- Name: assigned_workout_exercises assigned_workout_exercises_assigned_workout_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workout_exercises
    ADD CONSTRAINT assigned_workout_exercises_assigned_workout_id_fkey FOREIGN KEY (assigned_workout_id) REFERENCES public.assigned_workouts(id) ON DELETE CASCADE;


--
-- Name: assigned_workout_exercises assigned_workout_exercises_exercise_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workout_exercises
    ADD CONSTRAINT assigned_workout_exercises_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.exercises(id) ON DELETE SET NULL;


--
-- Name: assigned_workouts assigned_workouts_assigned_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workouts
    ADD CONSTRAINT assigned_workouts_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: assigned_workouts assigned_workouts_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workouts
    ADD CONSTRAINT assigned_workouts_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: assigned_workouts assigned_workouts_template_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assigned_workouts
    ADD CONSTRAINT assigned_workouts_template_id_fkey FOREIGN KEY (template_id) REFERENCES public.workouts(id) ON DELETE SET NULL;


--
-- Name: automation_logs automation_logs_rule_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.automation_logs
    ADD CONSTRAINT automation_logs_rule_id_fkey FOREIGN KEY (rule_id) REFERENCES public.automation_rules(id) ON DELETE CASCADE;


--
-- Name: automation_logs automation_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.automation_logs
    ADD CONSTRAINT automation_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: automation_rules automation_rules_action_template_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.automation_rules
    ADD CONSTRAINT automation_rules_action_template_id_fkey FOREIGN KEY (action_template_id) REFERENCES public.notification_templates(id) ON DELETE SET NULL;


--
-- Name: beta_feedbacks beta_feedbacks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.beta_feedbacks
    ADD CONSTRAINT beta_feedbacks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: daily_user_metrics daily_user_metrics_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.daily_user_metrics
    ADD CONSTRAINT daily_user_metrics_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: device_tokens device_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.device_tokens
    ADD CONSTRAINT device_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: effort_logs effort_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.effort_logs
    ADD CONSTRAINT effort_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: event_participants event_participants_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_participants
    ADD CONSTRAINT event_participants_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.community_events(id) ON DELETE CASCADE;


--
-- Name: event_participants event_participants_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_participants
    ADD CONSTRAINT event_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: exercise_reports exercise_reports_exercise_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_reports
    ADD CONSTRAINT exercise_reports_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.exercises(id) ON DELETE CASCADE;


--
-- Name: exercise_reports exercise_reports_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.exercise_reports
    ADD CONSTRAINT exercise_reports_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: event_participants fk_event_participants_profile; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_participants
    ADD CONSTRAINT fk_event_participants_profile FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: league_memberships fk_league_memberships_profiles; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT fk_league_memberships_profiles FOREIGN KEY (user_id) REFERENCES public.profiles(id);


--
-- Name: league_cohorts league_cohorts_league_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_cohorts
    ADD CONSTRAINT league_cohorts_league_id_fkey FOREIGN KEY (league_id) REFERENCES public.leagues(id);


--
-- Name: league_cohorts league_cohorts_season_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_cohorts
    ADD CONSTRAINT league_cohorts_season_id_fkey FOREIGN KEY (season_id) REFERENCES public.seasons(id);


--
-- Name: league_memberships league_memberships_cohort_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT league_memberships_cohort_id_fkey FOREIGN KEY (cohort_id) REFERENCES public.league_cohorts(id);


--
-- Name: league_memberships league_memberships_league_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT league_memberships_league_id_fkey FOREIGN KEY (league_id) REFERENCES public.leagues(id);


--
-- Name: league_memberships league_memberships_season_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT league_memberships_season_id_fkey FOREIGN KEY (season_id) REFERENCES public.seasons(id);


--
-- Name: league_memberships league_memberships_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.league_memberships
    ADD CONSTRAINT league_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: notification_batches notification_batches_rule_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_batches
    ADD CONSTRAINT notification_batches_rule_id_fkey FOREIGN KEY (rule_id) REFERENCES public.automation_rules(id) ON DELETE SET NULL;


--
-- Name: notifications notifications_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.notification_batches(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: profiles profiles_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: timer_sessions timer_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.timer_sessions
    ADD CONSTRAINT timer_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_badges user_badges_badge_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_badges
    ADD CONSTRAINT user_badges_badge_id_fkey FOREIGN KEY (badge_id) REFERENCES public.badges(id);


--
-- Name: user_badges user_badges_season_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_badges
    ADD CONSTRAINT user_badges_season_id_fkey FOREIGN KEY (season_id) REFERENCES public.seasons(id);


--
-- Name: user_badges user_badges_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_badges
    ADD CONSTRAINT user_badges_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_favorite_exercises user_favorite_exercises_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_favorite_exercises
    ADD CONSTRAINT user_favorite_exercises_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_favorite_workouts user_favorite_workouts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_favorite_workouts
    ADD CONSTRAINT user_favorite_workouts_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_measurements user_measurements_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_measurements
    ADD CONSTRAINT user_measurements_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_notification_preferences user_notification_preferences_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_notification_preferences
    ADD CONSTRAINT user_notification_preferences_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_quotas user_quotas_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_quotas
    ADD CONSTRAINT user_quotas_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: user_stats user_stats_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_stats
    ADD CONSTRAINT user_stats_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_workout_exercises user_workout_exercises_exercise_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_workout_exercises
    ADD CONSTRAINT user_workout_exercises_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.exercises(id) ON DELETE SET NULL;


--
-- Name: user_workout_exercises user_workout_exercises_workout_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_workout_exercises
    ADD CONSTRAINT user_workout_exercises_workout_id_fkey FOREIGN KEY (workout_id) REFERENCES public.user_workouts(id) ON DELETE CASCADE;


--
-- Name: user_workouts user_workouts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_workouts
    ADD CONSTRAINT user_workouts_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: water_consumption_logs water_consumption_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.water_consumption_logs
    ADD CONSTRAINT water_consumption_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: weekly_scores weekly_scores_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.weekly_scores
    ADD CONSTRAINT weekly_scores_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: workout_exercises workout_exercises_exercise_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workout_exercises
    ADD CONSTRAINT workout_exercises_exercise_id_fkey FOREIGN KEY (exercise_id) REFERENCES public.exercises(id) ON DELETE CASCADE;


--
-- Name: workout_exercises workout_exercises_workout_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workout_exercises
    ADD CONSTRAINT workout_exercises_workout_id_fkey FOREIGN KEY (workout_id) REFERENCES public.workouts(id) ON DELETE CASCADE;


--
-- Name: workout_sessions workout_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workout_sessions
    ADD CONSTRAINT workout_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: community_events Admin full access on events; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admin full access on events" ON public.community_events TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: event_participants Admin full access on participants; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admin full access on participants" ON public.event_participants TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: beta_feedbacks Admins can update feedback status; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can update feedback status" ON public.beta_feedbacks FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: beta_feedbacks Admins can view all feedbacks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Admins can view all feedbacks" ON public.beta_feedbacks FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: automation_logs Allow admin full access on automation_logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow admin full access on automation_logs" ON public.automation_logs TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: automation_rules Allow admin full access on automation_rules; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow admin full access on automation_rules" ON public.automation_rules TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: notification_batches Allow admin full access on batches; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow admin full access on batches" ON public.notification_batches TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: notification_templates Allow admin full access on notification_templates; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow admin full access on notification_templates" ON public.notification_templates TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = 'admin'::text)))));


--
-- Name: device_tokens Allow anonymous device token insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow anonymous device token insert" ON public.device_tokens FOR INSERT TO anon WITH CHECK ((user_id IS NULL));


--
-- Name: device_tokens Allow anonymous device token update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow anonymous device token update" ON public.device_tokens FOR UPDATE TO anon USING ((user_id IS NULL)) WITH CHECK ((user_id IS NULL));


--
-- Name: automation_rules Allow authenticated read on automation_rules; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow authenticated read on automation_rules" ON public.automation_rules FOR SELECT TO authenticated USING (true);


--
-- Name: notification_templates Allow authenticated read on notification_templates; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow authenticated read on notification_templates" ON public.notification_templates FOR SELECT TO authenticated USING (true);


--
-- Name: app_settings Allow read access to app_settings; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow read access to app_settings" ON public.app_settings FOR SELECT USING (true);


--
-- Name: equipment Allow read access to equipment; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow read access to equipment" ON public.equipment FOR SELECT USING (true);


--
-- Name: exercises Allow read access to exercises; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow read access to exercises" ON public.exercises FOR SELECT USING (true);


--
-- Name: muscle_aliases Allow read access to muscle_aliases; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow read access to muscle_aliases" ON public.muscle_aliases FOR SELECT USING (true);


--
-- Name: workout_exercises Allow read access to workout_exercises; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow read access to workout_exercises" ON public.workout_exercises FOR SELECT USING (true);


--
-- Name: workouts Allow read access to workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Allow read access to workouts" ON public.workouts FOR SELECT USING (true);


--
-- Name: device_tokens Anon users can insert device tokens; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anon users can insert device tokens" ON public.device_tokens FOR INSERT TO anon WITH CHECK (true);


--
-- Name: device_tokens Anon users can update device tokens; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anon users can update device tokens" ON public.device_tokens FOR UPDATE TO anon USING (true);


--
-- Name: app_crash_logs Anonymous users can insert crash logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anonymous users can insert crash logs" ON public.app_crash_logs FOR INSERT TO anon WITH CHECK ((user_id IS NULL));


--
-- Name: badges Anyone can read badges; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can read badges" ON public.badges FOR SELECT USING (true);


--
-- Name: exercise_effort_config Anyone can read effort config; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can read effort config" ON public.exercise_effort_config FOR SELECT USING (true);


--
-- Name: leagues Anyone can read leagues; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can read leagues" ON public.leagues FOR SELECT USING (true);


--
-- Name: seasons Anyone can read seasons; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Anyone can read seasons" ON public.seasons FOR SELECT USING (true);


--
-- Name: user_badges Authenticated can read all user badges; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Authenticated can read all user badges" ON public.user_badges FOR SELECT USING ((auth.role() = 'authenticated'::text));


--
-- Name: weekly_scores Authenticated can read all weekly scores; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Authenticated can read all weekly scores" ON public.weekly_scores FOR SELECT USING ((auth.role() = 'authenticated'::text));


--
-- Name: league_cohorts Authenticated can read cohorts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Authenticated can read cohorts" ON public.league_cohorts FOR SELECT TO authenticated USING (true);


--
-- Name: device_tokens Authenticated users can manage their device tokens; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Authenticated users can manage their device tokens" ON public.device_tokens TO authenticated USING (true) WITH CHECK (true);


--
-- Name: assigned_workout_exercises Members can view exercises of their assigned workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Members can view exercises of their assigned workouts" ON public.assigned_workout_exercises FOR SELECT USING ((assigned_workout_id IN ( SELECT assigned_workouts.id
   FROM public.assigned_workouts
  WHERE (assigned_workouts.member_id = auth.uid()))));


--
-- Name: assigned_workouts Members can view their own assigned workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Members can view their own assigned workouts" ON public.assigned_workouts FOR SELECT USING ((member_id = auth.uid()));


--
-- Name: community_events Public read active events; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Public read active events" ON public.community_events FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: device_tokens Service role has full access to device tokens; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Service role has full access to device tokens" ON public.device_tokens TO service_role USING (true) WITH CHECK (true);


--
-- Name: timer_sessions Users can DELETE own timer sessions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can DELETE own timer sessions" ON public.timer_sessions FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: water_consumption_logs Users can DELETE own water logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can DELETE own water logs" ON public.water_consumption_logs FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: user_workout_exercises Users can DELETE own workout exercises; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can DELETE own workout exercises" ON public.user_workout_exercises FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.user_workouts
  WHERE ((user_workouts.id = user_workout_exercises.workout_id) AND (user_workouts.user_id = auth.uid())))));


--
-- Name: workout_sessions Users can DELETE own workout sessions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can DELETE own workout sessions" ON public.workout_sessions FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: user_workouts Users can DELETE own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can DELETE own workouts" ON public.user_workouts FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: daily_user_metrics Users can INSERT own daily metrics; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can INSERT own daily metrics" ON public.daily_user_metrics FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: timer_sessions Users can INSERT own timer sessions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can INSERT own timer sessions" ON public.timer_sessions FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: water_consumption_logs Users can INSERT own water logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can INSERT own water logs" ON public.water_consumption_logs FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_workout_exercises Users can INSERT own workout exercises; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can INSERT own workout exercises" ON public.user_workout_exercises FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_workouts
  WHERE ((user_workouts.id = user_workout_exercises.workout_id) AND (user_workouts.user_id = auth.uid())))));


--
-- Name: workout_sessions Users can INSERT own workout sessions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can INSERT own workout sessions" ON public.workout_sessions FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_workouts Users can INSERT own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can INSERT own workouts" ON public.user_workouts FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: daily_user_metrics Users can SELECT own daily metrics; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can SELECT own daily metrics" ON public.daily_user_metrics FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: notifications Users can SELECT own notifications; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can SELECT own notifications" ON public.notifications FOR SELECT USING (((auth.uid() = user_id) AND (deleted_at IS NULL)));


--
-- Name: timer_sessions Users can SELECT own timer sessions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can SELECT own timer sessions" ON public.timer_sessions FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: water_consumption_logs Users can SELECT own water logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can SELECT own water logs" ON public.water_consumption_logs FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: workout_sessions Users can SELECT own workout sessions; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can SELECT own workout sessions" ON public.workout_sessions FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: daily_user_metrics Users can UPDATE own daily metrics; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can UPDATE own daily metrics" ON public.daily_user_metrics FOR UPDATE USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- Name: notifications Users can UPDATE own notifications; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can UPDATE own notifications" ON public.notifications FOR UPDATE USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_workout_exercises Users can UPDATE own workout exercises; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can UPDATE own workout exercises" ON public.user_workout_exercises FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.user_workouts
  WHERE ((user_workouts.id = user_workout_exercises.workout_id) AND (user_workouts.user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_workouts
  WHERE ((user_workouts.id = user_workout_exercises.workout_id) AND (user_workouts.user_id = auth.uid())))));


--
-- Name: user_workouts Users can UPDATE own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can UPDATE own workouts" ON public.user_workouts FOR UPDATE USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_favorite_exercises Users can delete own favorites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can delete own favorites" ON public.user_favorite_exercises FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: user_measurements Users can delete own measurements; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can delete own measurements" ON public.user_measurements FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: user_favorite_workouts Users can delete own workout favorites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can delete own workout favorites" ON public.user_favorite_workouts FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: app_crash_logs Users can insert crash logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert crash logs" ON public.app_crash_logs FOR INSERT TO authenticated WITH CHECK (((auth.uid() = user_id) OR (user_id IS NULL)));


--
-- Name: user_favorite_exercises Users can insert own favorites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own favorites" ON public.user_favorite_exercises FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: beta_feedbacks Users can insert own feedbacks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own feedbacks" ON public.beta_feedbacks FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_measurements Users can insert own measurements; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own measurements" ON public.user_measurements FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_notification_preferences Users can insert own preferences; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own preferences" ON public.user_notification_preferences FOR INSERT TO authenticated WITH CHECK ((auth.uid() = user_id));


--
-- Name: profiles Users can insert own profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own profile" ON public.profiles FOR INSERT WITH CHECK ((auth.uid() = id));


--
-- Name: user_stats Users can insert own stats; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own stats" ON public.user_stats FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_favorite_workouts Users can insert own workout favorites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can insert own workout favorites" ON public.user_favorite_workouts FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: event_participants Users can join events; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can join events" ON public.event_participants FOR INSERT TO authenticated WITH CHECK ((user_id = auth.uid()));


--
-- Name: event_participants Users can leave events; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can leave events" ON public.event_participants FOR DELETE TO authenticated USING ((user_id = auth.uid()));


--
-- Name: device_tokens Users can manage own device tokens; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can manage own device tokens" ON public.device_tokens TO authenticated USING (((auth.uid() = user_id) OR (user_id IS NULL))) WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_favorite_exercises Users can read own favorites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can read own favorites" ON public.user_favorite_exercises FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: user_favorite_workouts Users can read own workout favorites; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can read own workout favorites" ON public.user_favorite_workouts FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: user_notification_preferences Users can update own preferences; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can update own preferences" ON public.user_notification_preferences FOR UPDATE TO authenticated USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- Name: profiles Users can update own profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE TO authenticated USING ((auth.uid() = id)) WITH CHECK ((auth.uid() = id));


--
-- Name: user_stats Users can update own stats; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can update own stats" ON public.user_stats FOR UPDATE USING ((auth.uid() = user_id)) WITH CHECK ((auth.uid() = user_id));


--
-- Name: league_memberships Users can view cohort memberships; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view cohort memberships" ON public.league_memberships FOR SELECT TO authenticated USING ((((cohort_id IS NOT NULL) AND (cohort_id IN ( SELECT lm.cohort_id
   FROM public.league_memberships lm
  WHERE ((lm.user_id = auth.uid()) AND (lm.cohort_id IS NOT NULL))))) OR (league_id IN ( SELECT lm.league_id
   FROM public.league_memberships lm
  WHERE ((lm.user_id = auth.uid()) AND (lm.week_key = league_memberships.week_key))))));


--
-- Name: league_memberships Users can view league memberships; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view league memberships" ON public.league_memberships FOR SELECT TO authenticated, anon USING (true);


--
-- Name: effort_logs Users can view own effort logs; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own effort logs" ON public.effort_logs FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: beta_feedbacks Users can view own feedbacks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own feedbacks" ON public.beta_feedbacks FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: user_measurements Users can view own measurements; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own measurements" ON public.user_measurements FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: league_memberships Users can view own memberships; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own memberships" ON public.league_memberships FOR SELECT TO authenticated USING ((auth.uid() = user_id));


--
-- Name: event_participants Users can view own participation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own participation" ON public.event_participants FOR SELECT TO authenticated USING ((user_id = auth.uid()));


--
-- Name: user_notification_preferences Users can view own preferences; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own preferences" ON public.user_notification_preferences FOR SELECT TO authenticated USING ((auth.uid() = user_id));


--
-- Name: profiles Users can view own profile; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own profile" ON public.profiles FOR SELECT TO authenticated USING ((auth.uid() = id));


--
-- Name: user_quotas Users can view own quotas; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own quotas" ON public.user_quotas FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: user_stats Users can view own stats; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own stats" ON public.user_stats FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: weekly_scores Users can view own weekly scores; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own weekly scores" ON public.weekly_scores FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: user_workout_exercises Users can view own workout exercises; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own workout exercises" ON public.user_workout_exercises FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.user_workouts
  WHERE ((user_workouts.id = user_workout_exercises.workout_id) AND (user_workouts.user_id = auth.uid())))));


--
-- Name: user_workouts Users can view own workouts; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY "Users can view own workouts" ON public.user_workouts FOR SELECT TO authenticated USING ((auth.uid() = user_id));


--
-- Name: _email_check_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public._email_check_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: beta_feedbacks anon_insert_beta_feedbacks; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY anon_insert_beta_feedbacks ON public.beta_feedbacks FOR INSERT TO anon WITH CHECK ((user_id IS NULL));


--
-- Name: app_crash_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.app_crash_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: app_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: assigned_workout_exercises assigned_exercises_member_complete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_exercises_member_complete ON public.assigned_workout_exercises FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.assigned_workouts
  WHERE ((assigned_workouts.id = assigned_workout_exercises.assigned_workout_id) AND (assigned_workouts.member_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.assigned_workouts
  WHERE ((assigned_workouts.id = assigned_workout_exercises.assigned_workout_id) AND (assigned_workouts.member_id = auth.uid())))));


--
-- Name: assigned_workout_exercises assigned_exercises_member_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_exercises_member_read ON public.assigned_workout_exercises FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.assigned_workouts
  WHERE ((assigned_workouts.id = assigned_workout_exercises.assigned_workout_id) AND (assigned_workouts.member_id = auth.uid())))));


--
-- Name: assigned_workout_exercises assigned_exercises_trainer_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_exercises_trainer_delete ON public.assigned_workout_exercises FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workout_exercises assigned_exercises_trainer_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_exercises_trainer_insert ON public.assigned_workout_exercises FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workout_exercises assigned_exercises_trainer_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_exercises_trainer_read ON public.assigned_workout_exercises FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workout_exercises assigned_exercises_trainer_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_exercises_trainer_update ON public.assigned_workout_exercises FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workout_exercises; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.assigned_workout_exercises ENABLE ROW LEVEL SECURITY;

--
-- Name: assigned_workouts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.assigned_workouts ENABLE ROW LEVEL SECURITY;

--
-- Name: assigned_workouts assigned_workouts_member_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_workouts_member_read ON public.assigned_workouts FOR SELECT USING ((member_id = auth.uid()));


--
-- Name: assigned_workouts assigned_workouts_trainer_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_workouts_trainer_delete ON public.assigned_workouts FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workouts assigned_workouts_trainer_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_workouts_trainer_insert ON public.assigned_workouts FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workouts assigned_workouts_trainer_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_workouts_trainer_read ON public.assigned_workouts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: assigned_workouts assigned_workouts_trainer_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY assigned_workouts_trainer_update ON public.assigned_workouts FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['trainer'::text, 'admin'::text]))))));


--
-- Name: automation_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.automation_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: automation_rules; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.automation_rules ENABLE ROW LEVEL SECURITY;

--
-- Name: badges; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.badges ENABLE ROW LEVEL SECURITY;

--
-- Name: beta_feedbacks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.beta_feedbacks ENABLE ROW LEVEL SECURITY;

--
-- Name: community_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.community_events ENABLE ROW LEVEL SECURITY;

--
-- Name: daily_user_metrics; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.daily_user_metrics ENABLE ROW LEVEL SECURITY;

--
-- Name: device_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: effort_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.effort_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: equipment; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.equipment ENABLE ROW LEVEL SECURITY;

--
-- Name: event_participants; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_participants ENABLE ROW LEVEL SECURITY;

--
-- Name: exercise_effort_config; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.exercise_effort_config ENABLE ROW LEVEL SECURITY;

--
-- Name: exercise_reports; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.exercise_reports ENABLE ROW LEVEL SECURITY;

--
-- Name: exercise_reports exercise_reports_user_insert_only; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY exercise_reports_user_insert_only ON public.exercise_reports FOR INSERT TO authenticated WITH CHECK ((auth.uid() = user_id));


--
-- Name: exercises; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.exercises ENABLE ROW LEVEL SECURITY;

--
-- Name: user_favorite_workouts fav_workouts_delete_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY fav_workouts_delete_own ON public.user_favorite_workouts FOR DELETE USING ((auth.uid() = user_id));


--
-- Name: user_favorite_workouts fav_workouts_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY fav_workouts_insert_own ON public.user_favorite_workouts FOR INSERT WITH CHECK ((auth.uid() = user_id));


--
-- Name: user_favorite_workouts fav_workouts_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY fav_workouts_select_own ON public.user_favorite_workouts FOR SELECT USING ((auth.uid() = user_id));


--
-- Name: featured_contents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.featured_contents ENABLE ROW LEVEL SECURITY;

--
-- Name: featured_contents featured_contents_public_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY featured_contents_public_read ON public.featured_contents FOR SELECT USING (true);


--
-- Name: league_cohorts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.league_cohorts ENABLE ROW LEVEL SECURITY;

--
-- Name: league_memberships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.league_memberships ENABLE ROW LEVEL SECURITY;

--
-- Name: leagues; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.leagues ENABLE ROW LEVEL SECURITY;

--
-- Name: legal_documents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.legal_documents ENABLE ROW LEVEL SECURITY;

--
-- Name: legal_documents legal_documents_no_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY legal_documents_no_delete ON public.legal_documents FOR DELETE USING (false);


--
-- Name: legal_documents legal_documents_no_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY legal_documents_no_insert ON public.legal_documents FOR INSERT WITH CHECK (false);


--
-- Name: legal_documents legal_documents_no_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY legal_documents_no_update ON public.legal_documents FOR UPDATE USING (false) WITH CHECK (false);


--
-- Name: legal_documents legal_documents_select_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY legal_documents_select_all ON public.legal_documents FOR SELECT USING (true);


--
-- Name: muscle_aliases; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.muscle_aliases ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_batches; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_batches ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_templates; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_templates ENABLE ROW LEVEL SECURITY;

--
-- Name: notifications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

--
-- Name: profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: rpc_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.rpc_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: seasons; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.seasons ENABLE ROW LEVEL SECURITY;

--
-- Name: device_tokens service_role_full_access; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY service_role_full_access ON public.device_tokens TO service_role USING (true) WITH CHECK (true);


--
-- Name: timer_sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.timer_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: user_badges; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_badges ENABLE ROW LEVEL SECURITY;

--
-- Name: user_favorite_exercises; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_favorite_exercises ENABLE ROW LEVEL SECURITY;

--
-- Name: user_favorite_workouts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_favorite_workouts ENABLE ROW LEVEL SECURITY;

--
-- Name: user_measurements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_measurements ENABLE ROW LEVEL SECURITY;

--
-- Name: user_notification_preferences; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_notification_preferences ENABLE ROW LEVEL SECURITY;

--
-- Name: user_quotas; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_quotas ENABLE ROW LEVEL SECURITY;

--
-- Name: user_stats; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_stats ENABLE ROW LEVEL SECURITY;

--
-- Name: user_workout_exercises; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_workout_exercises ENABLE ROW LEVEL SECURITY;

--
-- Name: user_workouts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_workouts ENABLE ROW LEVEL SECURITY;

--
-- Name: water_consumption_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.water_consumption_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: weekly_scores; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.weekly_scores ENABLE ROW LEVEL SECURITY;

--
-- Name: workout_exercises; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.workout_exercises ENABLE ROW LEVEL SECURITY;

--
-- Name: workout_exercises workout_exercises_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workout_exercises_delete ON public.workout_exercises FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- Name: workout_exercises workout_exercises_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workout_exercises_insert ON public.workout_exercises FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- Name: workout_exercises workout_exercises_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workout_exercises_select ON public.workout_exercises FOR SELECT USING (true);


--
-- Name: workout_exercises workout_exercises_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workout_exercises_update ON public.workout_exercises FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- Name: workout_sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.workout_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: workouts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.workouts ENABLE ROW LEVEL SECURITY;

--
-- Name: workouts workouts_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workouts_delete ON public.workouts FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- Name: workouts workouts_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workouts_insert ON public.workouts FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- Name: workouts workouts_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workouts_select ON public.workouts FOR SELECT USING (true);


--
-- Name: workouts workouts_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY workouts_update ON public.workouts FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.profiles
  WHERE ((profiles.id = auth.uid()) AND (profiles.role = ANY (ARRAY['admin'::text, 'trainer'::text]))))));


--
-- PostgreSQL database dump complete
--

\unrestrict jd3r3afSc38Cs7LcT16jJabSOFM8Thcvp1qKaE2uZ8eX9sK9Xygk15YbXeASGNm

