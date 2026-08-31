-- ─────────────────────────────────────────────────────
-- Just One+ — Workout Sessions (Tamamlanan Antrenmanlar)
-- Migration: workout_sessions
-- Regular workout'ları (Serbest, Özel Rutin, WotD) persist eder.
-- JSONB for flexible exercises_data & exercise_results.
-- Performance indexes + RLS policies.
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) workout_sessions — Tamamlanan antrenman kayıtları
-- ═══════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.workout_sessions (
  id                         UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id                    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,

  -- Antrenman meta verisi
  workout_name               TEXT NOT NULL,                         -- Antrenman adı
  source_type                TEXT NOT NULL DEFAULT 'free',          -- 'free', 'custom', 'wotd', 'assigned'
  source_workout_id          UUID DEFAULT NULL,                    -- user_workouts FK (özel rutin ise)

  -- İstatistikler
  total_duration_seconds     INT NOT NULL DEFAULT 0,               -- Toplam süre (saniye)
  total_volume_kg            DOUBLE PRECISION DEFAULT 0,           -- kg × tekrar toplamı
  exercise_count             INT DEFAULT 0,                        -- Toplam egzersiz sayısı
  completed_exercise_count   INT DEFAULT 0,                        -- Tamamlanan egzersiz sayısı
  difficulty                 TEXT DEFAULT 'Orta Seviye',           -- Zorluk seviyesi
  estimated_calories         INT DEFAULT 0,                        -- Tahmini kalori (süre × 7 kcal)

  -- Detay verisi (JSONB)
  exercises_data             JSONB DEFAULT '[]'::jsonb,            -- ExerciseWithSets serializasyonu
  exercise_results           JSONB DEFAULT '{}'::jsonb,            -- ExerciseEntryResult map

  -- Zaman damgaları
  started_at                 TIMESTAMPTZ,                          -- Antrenman başlangıcı
  completed_at               TIMESTAMPTZ DEFAULT now() NOT NULL,   -- Antrenman bitişi
  created_at                 TIMESTAMPTZ DEFAULT now() NOT NULL    -- Kayıt oluşturma
);

-- ═══════════════════════════════════════════════════
-- 2) Performance Indexes
-- ═══════════════════════════════════════════════════

-- Kullanıcı bazlı sorgu (ana index)
CREATE INDEX IF NOT EXISTS idx_ws_user_id
  ON public.workout_sessions(user_id);

-- Kronolojik liste (en yeni üstte) — Activity Log ana sorgusu
CREATE INDEX IF NOT EXISTS idx_ws_user_date
  ON public.workout_sessions(user_id, completed_at DESC);

-- Kaynak tipine göre filtreleme
CREATE INDEX IF NOT EXISTS idx_ws_user_source
  ON public.workout_sessions(user_id, source_type);

-- ═══════════════════════════════════════════════════
-- 3) RLS — Row Level Security
-- ═══════════════════════════════════════════════════

ALTER TABLE public.workout_sessions ENABLE ROW LEVEL SECURITY;

-- Kullanıcılar SADECE kendi session'larını görebilir
CREATE POLICY "Users can SELECT own workout sessions"
  ON public.workout_sessions FOR SELECT
  USING (auth.uid() = user_id);

-- Kullanıcılar SADECE kendi adına session ekleyebilir
CREATE POLICY "Users can INSERT own workout sessions"
  ON public.workout_sessions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Kullanıcılar SADECE kendi session'larını silebilir
CREATE POLICY "Users can DELETE own workout sessions"
  ON public.workout_sessions FOR DELETE
  USING (auth.uid() = user_id);
