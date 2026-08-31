-- ─────────────────────────────────────────────────────
-- Just One+ — Security Advisory Fixes Round 2
-- Migration: 20260616_security_round2_fixes
--
-- Çözülen uyarılar:
--   lint 0028: anon_security_definer_function_executable
--   lint 0029: authenticated_security_definer_function_executable
--
-- Strateji:
--   • Kullanıcıya özgü fonksiyonlar (tek kullanıcı verisi) →
--     SECURITY INVOKER'a geçirildi. Altta yatan tablolarda
--     RLS zaten var; fonksiyon artık çağıranın yetkisiyle çalışır.
--     Başka bir kullanıcının UUID'ini verseler bile RLS boş sonuç
--     döner — veri sızıntısı olmaz.
--   • Çapraz kullanıcı veri okuyan fonksiyonlar (leaderboard vb.) →
--     SECURITY DEFINER zorunlu, 0029 uyarısı kasıtlı/kabul edildi.
--   • check_email_exists → anon erişimi kasıtlı (kayıt akışı).
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- 1) EKSİK REVOKE DÜZELTMELERİ (lint 0028 — anon erişimi)
-- Önceki migration'da kaçırılan fonksiyonlar.
-- ══════════════════════════════════════════════════════

-- get_volume_trend: anon erişimi kaldır (zaten authenticated GRANT mevcut)
REVOKE EXECUTE ON FUNCTION public.get_volume_trend(uuid, date, date) FROM anon;

-- get_workout_heatmap: anon erişimi kaldır (zaten authenticated GRANT mevcut)
REVOKE EXECUTE ON FUNCTION public.get_workout_heatmap(uuid, integer) FROM anon;

-- mark_all_notifications_read: anon GRANT verilmemişti ama
-- PUBLIC üzerinden hâlâ erişilebiliyordu — açıkça REVOKE et
REVOKE EXECUTE ON FUNCTION public.mark_all_notifications_read() FROM anon, public;

-- update_fcm_token: FCM token güncelleme — sadece authenticated kullanıcılar
-- Anon erişimi anlamsız ve tehlikeli (auth.uid() = NULL olur)
REVOKE EXECUTE ON FUNCTION public.update_fcm_token(text) FROM anon, public;
GRANT EXECUTE ON FUNCTION public.update_fcm_token(text) TO authenticated, service_role;


-- ══════════════════════════════════════════════════════
-- 2) SECURITY DEFINER → SECURITY INVOKER GEÇİŞİ
--    (lint 0029 — authenticated kullanıcı erişimi)
--
-- Bu fonksiyonlar sadece çağıran kullanıcının verisini okur.
-- Alttaki tablolarda RLS var → SECURITY INVOKER ile güvenli.
-- Başka bir kullanıcının UUID'ini verseler boş sonuç döner.
-- ══════════════════════════════════════════════════════

-- ── get_profile_stats ─────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_profile_stats(p_user_id UUID)
RETURNS TABLE(
  total_workouts         BIGINT,
  total_calories         BIGINT,
  total_duration_minutes BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: workout_sessions.user_id = auth.uid()
SET search_path = public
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

-- ── get_user_streak ───────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_user_streak(p_user_id UUID)
RETURNS TABLE(
  current_streak    INT,
  has_trained_today BOOLEAN
)
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: workout_sessions ve timer_sessions user_id = auth.uid()
SET search_path = public
AS $$
DECLARE
  v_today         DATE := CURRENT_DATE;
  v_streak        INT := 0;
  v_trained_today BOOLEAN := FALSE;
  v_check_date    DATE;
  v_found         BOOLEAN;
BEGIN
  -- Bugün antrenman yapılmış mı?
  SELECT EXISTS(
    SELECT 1 FROM public.workout_sessions ws
    WHERE ws.user_id = p_user_id
      AND (ws.completed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today
    UNION ALL
    SELECT 1 FROM public.timer_sessions ts
    WHERE ts.user_id = p_user_id
      AND (ts.created_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today
    LIMIT 1
  ) INTO v_trained_today;

  IF v_trained_today THEN
    v_check_date := v_today;
  ELSE
    v_check_date := v_today - 1;
  END IF;

  LOOP
    SELECT EXISTS(
      SELECT 1 FROM public.workout_sessions ws
      WHERE ws.user_id = p_user_id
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

-- ── get_water_report ──────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_water_report(p_user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: water_consumption_logs.user_id = auth.uid()
SET search_path = public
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

-- ── get_activity_report ───────────────────────────────
CREATE OR REPLACE FUNCTION public.get_activity_report(
  p_user_id   UUID,
  p_date_from DATE DEFAULT NULL,
  p_date_to   DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: workout_sessions.user_id = auth.uid()
SET search_path = public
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

-- ── get_muscle_distribution ───────────────────────────
CREATE OR REPLACE FUNCTION public.get_muscle_distribution(
  p_user_id   UUID,
  p_date_from DATE DEFAULT NULL,
  p_date_to   DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: workout_sessions.user_id = auth.uid()
SET search_path = public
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

-- ── get_volume_trend ──────────────────────────────────
CREATE OR REPLACE FUNCTION public.get_volume_trend(
  p_user_id   UUID,
  p_date_from DATE DEFAULT NULL,
  p_date_to   DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: workout_sessions.user_id = auth.uid()
SET search_path = public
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

-- ── get_workout_heatmap ───────────────────────────────
-- NOT: Bu fonksiyon hem workout_sessions hem timer_sessions
-- okur. Her iki tabloda da RLS var. SECURITY INVOKER güvenli.
CREATE OR REPLACE FUNCTION public.get_workout_heatmap(
  p_user_id UUID,
  p_year    INT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER   -- RLS: her iki tabloda da user_id = auth.uid()
SET search_path = public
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


-- ══════════════════════════════════════════════════════
-- 3) SECURITY INVOKER'A GEÇİLEN FONKSİYONLARIN
--    GRANT'LARİNI DÜZELT
--    (SECURITY INVOKER'da GRANT gereksiz ama temizlik için
--     önceki GRANT'ları doğruluyoruz)
-- ══════════════════════════════════════════════════════

-- SECURITY INVOKER fonksiyonlar artık anon'dan da çağrılmamalı:
REVOKE EXECUTE ON FUNCTION public.get_profile_stats(uuid)               FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_user_streak(uuid)                 FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_water_report(uuid)                FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_activity_report(uuid, date, date) FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_muscle_distribution(uuid, date, date) FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_volume_trend(uuid, date, date)    FROM anon, public;
REVOKE EXECUTE ON FUNCTION public.get_workout_heatmap(uuid, integer)    FROM anon, public;

-- Authenticated kullanıcılara GRANT ver:
GRANT EXECUTE ON FUNCTION public.get_profile_stats(uuid)               TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_streak(uuid)                 TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_water_report(uuid)                TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_activity_report(uuid, date, date) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_muscle_distribution(uuid, date, date) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_volume_trend(uuid, date, date)    TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_workout_heatmap(uuid, integer)    TO authenticated, service_role;


-- ══════════════════════════════════════════════════════
-- 4) KASITLI OLARAK BIRAKILANLAR (açıklama)
-- ══════════════════════════════════════════════════════

-- check_email_exists (anon 0028):
--   KASITLI. Kayıt ekranında e-posta kontrolü için anon çağırması
--   gerekir. Sadece boolean döner — e-posta adresi sızdırmaz.
--   Supabase Advisory uyarısı kabul edilmiştir.

-- get_leaderboard, get_user_rank, get_ranking_trend (authenticated 0029):
--   KASITLI. Liderlik tablosu TÜM kullanıcıların verilerini okur.
--   SECURITY DEFINER zorunlu; SECURITY INVOKER'a geçilse RLS
--   sadece kendi sessionları döner ve liderlik çalışmaz.
--   Supabase Advisory uyarısı kabul edilmiştir.

-- mark_all_notifications_read (authenticated 0029):
--   KASITLI. Fonksiyon auth.uid() kullanır — dışarıdan parametre
--   almaz. Authenticated çağırması doğru ve güvenlidir.

-- update_fcm_token (authenticated 0029):
--   KASITLI. Authenticated kullanıcı kendi FCM token'ını günceller.
