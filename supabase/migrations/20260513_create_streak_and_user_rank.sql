-- ─────────────────────────────────────────────────────
-- Just One+ — Streak & User Rank RPC Fonksiyonları
-- Haftalık seri hesaplama + tek kullanıcı sıralama sorgusu.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. RPC: get_user_streak
-- Kullanıcının ardışık antrenman günlerini hesaplar.
--
-- MANTIK:
-- • workout_sessions.completed_at VE timer_sessions.created_at
--   tablolarından UNION ile benzersiz antrenman günleri çıkarılır.
-- • "Bugün" henüz antrenman yapılmamışsa seri kırılmış sayılmaz;
--   dünden geriye doğru ardışık günler kontrol edilir.
-- • Bugün antrenman yapılmışsa, bugünden geriye doğru sayılır.
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.get_user_streak(p_user_id UUID)
RETURNS TABLE(
  current_streak  INT,
  has_trained_today BOOLEAN
) AS $$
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

  -- Başlangıç noktası: bugün yapıldıysa bugünden, yapılmadıysa dünden başla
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
        AND (ws.completed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_check_date
      UNION ALL
      SELECT 1 FROM public.timer_sessions ts
      WHERE ts.user_id = p_user_id
        AND (ts.created_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_check_date
      LIMIT 1
    ) INTO v_found;

    IF NOT v_found THEN
      EXIT;
    END IF;

    v_streak := v_streak + 1;
    v_check_date := v_check_date - 1;
  END LOOP;

  current_streak := v_streak;
  has_trained_today := v_trained_today;
  RETURN NEXT;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ══════════════════════════════════════════════════════
-- 2. RPC: get_user_rank
-- Tek bir kullanıcının belirli periyottaki sıralamasını döner.
-- get_leaderboard'un LIMIT 100 kısıtlamasını aşar.
-- Ana sayfa sıralama kartı ve sticky card için kullanılır.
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
      CASE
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
