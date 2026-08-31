-- ─────────────────────────────────────────────────────
-- Just One+ — Profiles & User Stats Migration
-- 7 Aşamalı Onboarding & Registration akışı için
-- temel kullanıcı profili ve biometrik veri tabloları.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- TABLO 1: profiles — Temel Kullanıcı Bilgileri
-- auth.users ile 1:1 ilişki (FK + PK aynı UUID)
-- ══════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.profiles (
  id                    UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  first_name            TEXT,
  last_name             TEXT,
  date_of_birth         DATE,
  gender                TEXT CHECK (gender IN ('male', 'female', 'other')),
  avatar_url            TEXT,
  role                  TEXT NOT NULL DEFAULT 'member'
                          CHECK (role IN ('member', 'trainer', 'admin')),
  onboarding_completed  BOOLEAN NOT NULL DEFAULT FALSE,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);

-- ══════════════════════════════════════════════════════
-- TABLO 2: user_stats — Biometrik & Fitness Hedefleri
-- Kalori hesaplamaları ve kişiselleştirilmiş antrenman
-- önerileri için kritik veri tablosu.
-- ══════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.user_stats (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  height_cm       NUMERIC(5,1) DEFAULT 170.0,
  weight_kg       NUMERIC(5,1) DEFAULT 70.0,
  fitness_level   TEXT DEFAULT 'beginner'
                    CHECK (fitness_level IN ('beginner', 'intermediate', 'advanced', 'elite')),
  primary_goal    TEXT DEFAULT 'general_fitness'
                    CHECK (primary_goal IN ('weight_loss', 'muscle_gain', 'general_fitness')),
  days_per_week   INTEGER DEFAULT 3
                    CHECK (days_per_week BETWEEN 1 AND 7),
  equipment       TEXT DEFAULT 'gym'
                    CHECK (equipment IN ('gym', 'home', 'outdoor')),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT unique_user_stats UNIQUE (user_id)
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_user_stats_user_id ON public.user_stats(user_id);

-- ══════════════════════════════════════════════════════
-- RLS POLİTİKALARI — profiles
-- ══════════════════════════════════════════════════════
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile"
  ON public.profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON public.profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- ══════════════════════════════════════════════════════
-- RLS POLİTİKALARI — user_stats
-- ══════════════════════════════════════════════════════
ALTER TABLE public.user_stats ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own stats"
  ON public.user_stats FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own stats"
  ON public.user_stats FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own stats"
  ON public.user_stats FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- ══════════════════════════════════════════════════════
-- NOT: Otomatik profil oluşturma trigger'ı KALDIRILDI.
-- Profil, uygulama tarafından onboarding tamamlandığında
-- (7. adım sonunda) INSERT edilir.
-- Bkz: 20260512_drop_auto_profile_trigger.sql
-- ══════════════════════════════════════════════════════

-- ══════════════════════════════════════════════════════
-- TRIGGER: updated_at otomatik güncelleme
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_profiles_updated_at ON public.profiles;
CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

DROP TRIGGER IF EXISTS update_user_stats_updated_at ON public.user_stats;
CREATE TRIGGER update_user_stats_updated_at
  BEFORE UPDATE ON public.user_stats
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();
