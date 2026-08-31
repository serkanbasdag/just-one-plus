-- ─────────────────────────────────────────────────────
-- Just One+ — Anti-Cheat Streak Validation
-- workout_sessions tablosuna is_valid_for_streak kolonu eklenir.
-- get_user_streak RPC fonksiyonu sadece geçerli kayıtları sayar.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. YENİ KOLON: is_valid_for_streak
-- Streak'e sayılabilmesi için:
--   • total_duration_seconds >= 600 (10 dakika)
--   • completed_exercise_count >= 1
-- ══════════════════════════════════════════════════════
ALTER TABLE public.workout_sessions
ADD COLUMN IF NOT EXISTS is_valid_for_streak BOOLEAN NOT NULL DEFAULT FALSE;

-- Mevcut kayıtları geriye dönük güncelle
UPDATE public.workout_sessions
SET is_valid_for_streak = TRUE
WHERE total_duration_seconds >= 600
  AND completed_exercise_count >= 1;

-- ══════════════════════════════════════════════════════
-- 2. RPC GÜNCELLEME: get_user_streak
-- Sadece is_valid_for_streak = TRUE olan workout_sessions
-- kayıtlarını ardışık gün hesaplamasına dahil eder.
-- timer_sessions filtre dışı — kendi validasyonu var.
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
  -- Bugün geçerli antrenman yapılmış mı?
  SELECT EXISTS(
    SELECT 1 FROM public.workout_sessions ws
    WHERE ws.user_id = p_user_id
      AND ws.is_valid_for_streak = TRUE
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
        AND ws.is_valid_for_streak = TRUE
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
