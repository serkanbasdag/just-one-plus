-- ─────────────────────────────────────────────────────
-- Just One+ — Daily User Metrics (Günlük Aktivite Verileri)
-- Migration: daily_user_metrics
-- Historical Snapshotting: Her gün hedeflerle birlikte mühürlenir.
-- Performance indexes + RLS policies.
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) daily_user_metrics — Günlük aktivite kaydı
-- ═══════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.daily_user_metrics (
  id                UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id           UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  metric_date       DATE NOT NULL,

  -- Antrenman metrikleri
  workout_minutes   INT NOT NULL DEFAULT 0,
  workout_goal      INT NOT NULL DEFAULT 60,           -- Günlük hedef (dk)

  -- Kalori metrikleri
  calories_burned   INT NOT NULL DEFAULT 0,
  calories_goal     INT NOT NULL DEFAULT 500,          -- Günlük hedef (kcal)

  -- Su tüketimi metrikleri
  water_liters      DECIMAL(4,2) NOT NULL DEFAULT 0.0,
  water_goal        DECIMAL(4,2) NOT NULL DEFAULT 3.0, -- Günlük hedef (L)

  -- Zaman damgaları
  created_at        TIMESTAMPTZ DEFAULT now() NOT NULL,
  updated_at        TIMESTAMPTZ DEFAULT now() NOT NULL,

  -- Benzersizlik: Kullanıcı başına günde tek kayıt
  CONSTRAINT uq_user_metric_date UNIQUE (user_id, metric_date)
);

-- ═══════════════════════════════════════════════════
-- 2) Performance Indexes
-- ═══════════════════════════════════════════════════

-- Haftalık batch fetch — Ana sorgu indexi
-- "Bu hafta pazartesiden pazara kadar tüm kayıtları getir"
CREATE INDEX IF NOT EXISTS idx_daily_metrics_user_date
  ON public.daily_user_metrics(user_id, metric_date);

-- Kronolojik sıralama (en yeni önce)
CREATE INDEX IF NOT EXISTS idx_daily_metrics_date_desc
  ON public.daily_user_metrics(user_id, metric_date DESC);

-- ═══════════════════════════════════════════════════
-- 3) updated_at Trigger — Otomatik güncelleme
-- ═══════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION update_daily_metrics_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_daily_metrics_updated_at
  BEFORE UPDATE ON public.daily_user_metrics
  FOR EACH ROW
  EXECUTE FUNCTION update_daily_metrics_updated_at();

-- ═══════════════════════════════════════════════════
-- 4) RLS — Row Level Security
-- ═══════════════════════════════════════════════════

ALTER TABLE public.daily_user_metrics ENABLE ROW LEVEL SECURITY;

-- Kullanıcılar SADECE kendi metriklerini görebilir
CREATE POLICY "Users can SELECT own daily metrics"
  ON public.daily_user_metrics FOR SELECT
  USING (auth.uid() = user_id);

-- Kullanıcılar SADECE kendi adına metrik ekleyebilir
CREATE POLICY "Users can INSERT own daily metrics"
  ON public.daily_user_metrics FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Kullanıcılar SADECE kendi metriklerini güncelleyebilir
CREATE POLICY "Users can UPDATE own daily metrics"
  ON public.daily_user_metrics FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);
