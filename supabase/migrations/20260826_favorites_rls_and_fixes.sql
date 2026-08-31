-- ══════════════════════════════════════════════════════
-- Migration: Favorites RLS, Rollback RPC and Profile Gender Fixes
-- Description:
-- 1. Creates user_favorite_workouts table and RLS policies
-- 2. Adds rollback_effort_score RPC to revert effort points
-- 3. Updates profiles.gender constraint to include 'prefer_not_to_say'
-- ══════════════════════════════════════════════════════

-- ══════════════════════════════════════════════════════
-- 1. user_favorite_workouts — Favori Antrenman Tablosu
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.user_favorite_workouts (
  id             UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id        UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  workout_id     UUID NOT NULL,
  workout_source TEXT NOT NULL DEFAULT 'template',
  created_at     TIMESTAMPTZ DEFAULT now() NOT NULL,
  CONSTRAINT uq_user_favorite_workout UNIQUE (user_id, workout_id)
);

CREATE INDEX IF NOT EXISTS idx_user_fav_workouts_user_id
  ON public.user_favorite_workouts(user_id);

ALTER TABLE public.user_favorite_workouts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "fav_workouts_select_own"
  ON public.user_favorite_workouts FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "fav_workouts_insert_own"
  ON public.user_favorite_workouts FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "fav_workouts_delete_own"
  ON public.user_favorite_workouts FOR DELETE
  USING (auth.uid() = user_id);

-- ══════════════════════════════════════════════════════
-- 2. rollback_effort_score — RPC for Reverting Effort Logs
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.rollback_effort_score(
  p_source_id TEXT DEFAULT NULL,
  p_source_type TEXT DEFAULT NULL,
  p_log_id TEXT DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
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

-- ══════════════════════════════════════════════════════
-- 3. profiles.gender CHECK constraint update
-- ══════════════════════════════════════════════════════

-- Drop existing constraint
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_gender_check;

-- Migrate existing 'other' values BEFORE adding new constraint
UPDATE public.profiles SET gender = 'prefer_not_to_say' WHERE gender = 'other';

-- Add new constraint (without 'other' — already migrated)
ALTER TABLE public.profiles ADD CONSTRAINT chk_gender
  CHECK (gender IN ('male', 'female', 'prefer_not_to_say'));
