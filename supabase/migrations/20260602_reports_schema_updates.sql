-- ─────────────────────────────────────────────────────
-- Just One+ — Reports Schema Updates
-- Migration: Raporlarım (My Reports) için gerekli
-- veritabanı değişiklikleri.
--
-- 1) workout_sessions → target_muscles, location, metric_date
-- 2) user_stats → target_weight_kg
-- 3) activity_logs_view güncelleme
-- 4) 5 yeni RPC fonksiyonu
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) workout_sessions — Yeni kolonlar
-- ═══════════════════════════════════════════════════

-- Denormalize kas hedefleri — RPC aggregation performansı için kritik.
-- Antrenman bitiminde Dart tarafında hesaplanıp yazılır.
ALTER TABLE public.workout_sessions
  ADD COLUMN IF NOT EXISTS target_muscles TEXT[] DEFAULT '{}';

-- Antrenman lokasyonu — İçgörüler ve raporlar için.
-- Değerler: 'gym', 'home', 'outdoor'
ALTER TABLE public.workout_sessions
  ADD COLUMN IF NOT EXISTS location TEXT DEFAULT 'gym';

-- metric_date zaten var mı kontrol et (önceki migration'da eklenmiş olabilir)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'workout_sessions' AND column_name = 'metric_date'
  ) THEN
    ALTER TABLE public.workout_sessions
      ADD COLUMN metric_date DATE DEFAULT CURRENT_DATE;
  END IF;
END $$;

-- Kas hedefleri üzerinden filtreleme indexi (GIN — dizi arama)
CREATE INDEX IF NOT EXISTS idx_ws_target_muscles
  ON public.workout_sessions USING GIN (target_muscles);

-- metric_date üzerinden heatmap sorgulama indexi
CREATE INDEX IF NOT EXISTS idx_ws_metric_date
  ON public.workout_sessions(user_id, metric_date);

-- ═══════════════════════════════════════════════════
-- 2) user_stats — Hedef kilo
-- ═══════════════════════════════════════════════════

ALTER TABLE public.user_stats
  ADD COLUMN IF NOT EXISTS target_weight_kg NUMERIC(5,2) DEFAULT NULL;

-- ═══════════════════════════════════════════════════
-- 3) activity_logs_view — Yeni kolonları dahil et
-- ═══════════════════════════════════════════════════

DROP VIEW IF EXISTS public.activity_logs_view;

CREATE VIEW public.activity_logs_view AS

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
  GREATEST(ROUND(total_duration_seconds / 60.0 * 7), 0)::int
                                    AS estimated_calories,
  config                            AS detail_data,
  round_logs                        AS detail_logs,
  NULL::text                        AS difficulty,
  NULL::text                        AS rpe_level,
  NULL::int                         AS heart_rate_avg,
  '{}'::text[]                      AS target_muscles,
  NULL::text                        AS location,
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
  rpe_level,
  heart_rate_avg,
  target_muscles,
  location,
  completed_at,
  created_at

FROM public.workout_sessions;


-- ═══════════════════════════════════════════════════
-- 4) RPC: get_activity_report
-- Aktivite sekmesinin ana veri kaynağı.
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_activity_report(
  p_user_id UUID,
  p_date_from DATE DEFAULT NULL,
  p_date_to   DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_result JSONB;
  v_from   DATE;
  v_to     DATE;
BEGIN
  -- Varsayılan tarih aralığı: son 7 gün
  v_from := COALESCE(p_date_from, CURRENT_DATE - INTERVAL '7 days');
  v_to   := COALESCE(p_date_to, CURRENT_DATE);

  SELECT jsonb_build_object(
    -- Genel istatistikler
    'total_sessions', COUNT(*),
    'total_duration_seconds', COALESCE(SUM(total_duration_seconds), 0),
    'total_calories', COALESCE(SUM(estimated_calories), 0),
    'total_volume_kg', COALESCE(SUM(total_volume_kg), 0)::numeric(10,1),

    -- Günlük dağılım (çubuk grafik için)
    'daily_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
          'date', d.day::text,
          'sessions', d.cnt,
          'calories', d.cal,
          'duration_seconds', d.dur
        ) ORDER BY d.day
      ), '[]'::jsonb)
      FROM (
        SELECT
          metric_date AS day,
          COUNT(*)::int AS cnt,
          COALESCE(SUM(estimated_calories), 0)::int AS cal,
          COALESCE(SUM(total_duration_seconds), 0)::int AS dur
        FROM public.workout_sessions
        WHERE user_id = p_user_id
          AND metric_date BETWEEN v_from AND v_to
        GROUP BY metric_date
      ) d
    ),

    -- Gün-of-week dağılımı (Pzt=1...Paz=7)
    'dow_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
          'dow', dw.dow,
          'count', dw.cnt
        ) ORDER BY dw.dow
      ), '[]'::jsonb)
      FROM (
        SELECT
          EXTRACT(ISODOW FROM completed_at)::int AS dow,
          COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id
          AND metric_date BETWEEN v_from AND v_to
        GROUP BY EXTRACT(ISODOW FROM completed_at)
      ) dw
    ),

    -- RPE dağılımı
    'rpe_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
          'level', r.rpe_level,
          'count', r.cnt
        )
      ), '[]'::jsonb)
      FROM (
        SELECT
          COALESCE(rpe_level, 'none') AS rpe_level,
          COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id
          AND metric_date BETWEEN v_from AND v_to
        GROUP BY rpe_level
      ) r
    ),

    -- Kaynak tipi dağılımı (free/custom/wotd/assigned)
    'source_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
          'source', s.source_type,
          'count', s.cnt
        )
      ), '[]'::jsonb)
      FROM (
        SELECT
          source_type,
          COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id
          AND metric_date BETWEEN v_from AND v_to
        GROUP BY source_type
      ) s
    ),

    -- Lokasyon dağılımı (gym/home/outdoor)
    'location_breakdown', (
      SELECT COALESCE(jsonb_agg(
        jsonb_build_object(
          'location', l.loc,
          'count', l.cnt
        )
      ), '[]'::jsonb)
      FROM (
        SELECT
          COALESCE(location, 'gym') AS loc,
          COUNT(*)::int AS cnt
        FROM public.workout_sessions
        WHERE user_id = p_user_id
          AND metric_date BETWEEN v_from AND v_to
        GROUP BY location
      ) l
    ),

    -- Önceki dönem karşılaştırması (değişim hesaplama için)
    'prev_total_sessions', (
      SELECT COUNT(*)
      FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND metric_date BETWEEN (v_from - (v_to - v_from + 1)) AND (v_from - 1)
    ),
    'prev_total_calories', (
      SELECT COALESCE(SUM(estimated_calories), 0)
      FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND metric_date BETWEEN (v_from - (v_to - v_from + 1)) AND (v_from - 1)
    )
  ) INTO v_result
  FROM public.workout_sessions
  WHERE user_id = p_user_id
    AND metric_date BETWEEN v_from AND v_to;

  RETURN COALESCE(v_result, '{}'::jsonb);
END;
$$;


-- ═══════════════════════════════════════════════════
-- 5) RPC: get_muscle_distribution
-- Kas grubu dağılımı (Radar chart + ranking)
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_muscle_distribution(
  p_user_id   UUID,
  p_date_from DATE DEFAULT NULL,
  p_date_to   DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_from DATE;
  v_to   DATE;
BEGIN
  v_from := COALESCE(p_date_from, CURRENT_DATE - INTERVAL '30 days');
  v_to   := COALESCE(p_date_to, CURRENT_DATE);

  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'muscle', m.muscle,
        'count', m.cnt
      ) ORDER BY m.cnt DESC
    )
    FROM (
      SELECT
        unnest(target_muscles) AS muscle,
        COUNT(*)::int AS cnt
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


-- ═══════════════════════════════════════════════════
-- 6) RPC: get_workout_heatmap
-- GitHub-stili yıllık aktivite haritası
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_workout_heatmap(
  p_user_id UUID,
  p_year    INT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_year INT;
BEGIN
  v_year := COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE)::int);

  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'date', h.day::text,
        'count', h.cnt
      )
    )
    FROM (
      SELECT
        metric_date AS day,
        COUNT(*)::int AS cnt
      FROM public.workout_sessions ws
      WHERE ws.user_id = p_user_id
        AND EXTRACT(YEAR FROM metric_date) = v_year
      GROUP BY metric_date

      UNION ALL

      SELECT
        created_at::date AS day,
        COUNT(*)::int AS cnt
      FROM public.timer_sessions ts
      WHERE ts.user_id = p_user_id
        AND EXTRACT(YEAR FROM created_at) = v_year
      GROUP BY created_at::date
    ) h
  ), '[]'::jsonb);
END;
$$;


-- ═══════════════════════════════════════════════════
-- 7) RPC: get_volume_trend
-- Toplam hacim zaman serisi
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_volume_trend(
  p_user_id   UUID,
  p_date_from DATE DEFAULT NULL,
  p_date_to   DATE DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_from DATE;
  v_to   DATE;
BEGIN
  v_from := COALESCE(p_date_from, CURRENT_DATE - INTERVAL '30 days');
  v_to   := COALESCE(p_date_to, CURRENT_DATE);

  RETURN COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'date', t.day::text,
        'volume', t.vol
      ) ORDER BY t.day
    )
    FROM (
      SELECT
        metric_date AS day,
        COALESCE(SUM(total_volume_kg), 0)::numeric(10,1) AS vol
      FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND metric_date BETWEEN v_from AND v_to
      GROUP BY metric_date
    ) t
  ), '[]'::jsonb);
END;
$$;


-- ═══════════════════════════════════════════════════
-- 8) RPC: get_ranking_trend
-- Aylık sıralama pozisyon değişimi
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_ranking_trend(
  p_user_id UUID,
  p_months  INT DEFAULT 6
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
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
