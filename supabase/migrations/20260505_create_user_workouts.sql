-- ─────────────────────────────────────────────────────
-- Just One+ — User Custom Workouts (Kendi Rutinim)
-- Migration: user_workouts + user_workout_exercises
-- RLS: Kullanıcılar SADECE kendi verilerini CRUD yapabilir.
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) user_workouts — Kullanıcının oluşturduğu antrenmanlar
-- ═══════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.user_workouts (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name          TEXT NOT NULL,
  description   TEXT,
  workout_type  INT DEFAULT 0,           -- 0 = Liste, 1 = Sıralı (Klasik)
  level         TEXT DEFAULT 'Başlangıç', -- Başlangıç / Orta / İleri
  target_area   TEXT[] DEFAULT '{}',      -- Odak bölgeleri (çoklu seçim)
  goal          TEXT DEFAULT 'Kilo Vermek',
  category      TEXT DEFAULT 'Kuvvet',
  duration_minutes INT DEFAULT 10,
  created_at    TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Index: Kullanıcı bazlı hızlı sorgu
CREATE INDEX IF NOT EXISTS idx_user_workouts_user_id ON public.user_workouts(user_id);

-- ═══════════════════════════════════════════════════
-- 2) user_workout_exercises — Antrenman içindeki egzersizler/dinlenmeler
-- 
═══════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.user_workout_exercises (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  workout_id    UUID NOT NULL REFERENCES public.user_workouts(id) ON DELETE CASCADE,
  exercise_id   UUID REFERENCES public.exercises(id) ON DELETE SET NULL,
  item_type     TEXT NOT NULL DEFAULT 'exercise',  -- 'exercise' veya 'rest'
  sets          INT DEFAULT 3,
  reps          INT DEFAULT 12,
  weight_kg     DOUBLE PRECISION DEFAULT 0,
  rest_seconds  INT DEFAULT 30,
  order_index   INT DEFAULT 0,
  entry_type    INT DEFAULT 0,    -- 0 = reps, 1 = duration, 2 = distance
  primary_value INT DEFAULT 12    -- Tekrar sayısı / saniye / metre
);

-- Index: workout_id bazlı hızlı sorgu + sıralama
CREATE INDEX IF NOT EXISTS idx_user_workout_exercises_workout_id
  ON public.user_workout_exercises(workout_id, order_index);

-- ═══════════════════════════════════════════════════
-- 3) RLS — Row Level Security
-- ═══════════════════════════════════════════════════

-- user_workouts RLS
ALTER TABLE public.user_workouts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can SELECT own workouts"
  ON public.user_workouts FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can INSERT own workouts"
  ON public.user_workouts FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can UPDATE own workouts"
  ON public.user_workouts FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can DELETE own workouts"
  ON public.user_workouts FOR DELETE
  USING (auth.uid() = user_id);

-- user_workout_exercises RLS
-- workout_id üzerinden dolaylı user_id kontrolü
ALTER TABLE public.user_workout_exercises ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can SELECT own workout exercises"
  ON public.user_workout_exercises FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.user_workouts
      WHERE id = workout_id AND user_id = auth.uid()
    )
  );

CREATE POLICY "Users can INSERT own workout exercises"
  ON public.user_workout_exercises FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.user_workouts
      WHERE id = workout_id AND user_id = auth.uid()
    )
  );

CREATE POLICY "Users can UPDATE own workout exercises"
  ON public.user_workout_exercises FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.user_workouts
      WHERE id = workout_id AND user_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.user_workouts
      WHERE id = workout_id AND user_id = auth.uid()
    )
  );

CREATE POLICY "Users can DELETE own workout exercises"
  ON public.user_workout_exercises FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM public.user_workouts
      WHERE id = workout_id AND user_id = auth.uid()
    )
  );
