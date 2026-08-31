-- ─────────────────────────────────────────────────────
-- Just One+ — Leaderboard Anti-Cheat Filtresi
-- get_leaderboard ve get_user_rank RPC fonksiyonlarında
-- sadece is_valid_for_streak = TRUE olan antrenmanları say.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. RPC: get_leaderboard — Anti-Cheat filtresi
-- Puan formülü: antrenman*50 + dakika*2 + kalori*0.1
-- Sadece geçerli (10dk+ ve 1+ egzersiz) antrenmanları sayar.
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


-- ══════════════════════════════════════════════════════
-- 2. RPC: get_user_rank — Anti-Cheat filtresi
-- Tek bir kullanıcının belirli periyottaki sıralamasını döner.
-- Sadece geçerli (10dk+ ve 1+ egzersiz) antrenmanları sayar.
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.get_user_rank(
  p_user_id UUID,
  p_period  TEXT,               -- 'monthly', 'yearly', 'allTime'
  p_date    TEXT DEFAULT NULL   -- 'YYYY-MM' veya 'YYYY'
)
RETURNS TABLE(
  user_rank       BIGINT,
  user_score      BIGINT,
  total_players   BIGINT,
  workout_count   BIGINT,
  total_minutes   BIGINT
) AS $$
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
$$ LANGUAGE plpgsql SECURITY DEFINER;
