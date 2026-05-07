-- ─────────────────────────────────────────────────────
-- Just One+ — Timer Sessions (Antrenman Geçmişi)
-- Migration: timer_sessions
-- Performance indexes + RLS policies.
-- JSONB for flexible round_logs & config storage.
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) timer_sessions — Zamanlayıcı antrenman kayıtları
-- ═══════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.timer_sessions (
  id                     UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id                UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  module_type            TEXT NOT NULL,                    -- 'amrap','forTime','emom','tabata'
  config                 JSONB NOT NULL DEFAULT '{}',      -- TimerConfig serializasyonu
  total_duration_seconds INT NOT NULL DEFAULT 0,           -- Toplam süre (saniye)
  round_count            INT DEFAULT 0,                    -- Kullanıcının tıkladığı tur sayısı
  avg_round_seconds      DECIMAL(10,2) DEFAULT 0,          -- Ortalama tur süresi
  round_logs             JSONB DEFAULT '[]'::jsonb,        -- List<RoundLog> serializasyonu
  created_at             TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Yorum: round_logs JSONB yapısı
-- [
--   {
--     "round_index": 1,
--     "label": "Tur 1",
--     "block_label": "AMRAP 1/2",
--     "timestamp_seconds": 14,
--     "split_seconds": 14,
--     "was_skipped": false
--   },
--   ...
-- ]

-- ═══════════════════════════════════════════════════
-- 2) Performance Indexes
-- ═══════════════════════════════════════════════════

-- Kullanıcı bazlı sorgu (ana index)
CREATE INDEX IF NOT EXISTS idx_timer_sessions_user_id
  ON public.timer_sessions(user_id);

-- Modüle göre filtreleme (setup ekranı geçmişi)
CREATE INDEX IF NOT EXISTS idx_timer_sessions_user_module
  ON public.timer_sessions(user_id, module_type);

-- Kronolojik liste (en yeni üstte)
CREATE INDEX IF NOT EXISTS idx_timer_sessions_created
  ON public.timer_sessions(user_id, created_at DESC);

-- ═══════════════════════════════════════════════════
-- 3) RLS — Row Level Security
-- ═══════════════════════════════════════════════════

ALTER TABLE public.timer_sessions ENABLE ROW LEVEL SECURITY;

-- Kullanıcılar SADECE kendi session'larını görebilir
CREATE POLICY "Users can SELECT own timer sessions"
  ON public.timer_sessions FOR SELECT
  USING (auth.uid() = user_id);

-- Kullanıcılar SADECE kendi adına session ekleyebilir
CREATE POLICY "Users can INSERT own timer sessions"
  ON public.timer_sessions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Kullanıcılar SADECE kendi session'larını silebilir
CREATE POLICY "Users can DELETE own timer sessions"
  ON public.timer_sessions FOR DELETE
  USING (auth.uid() = user_id);
