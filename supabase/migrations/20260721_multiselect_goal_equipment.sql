-- ═══════════════════════════════════════════════════
-- Just One+ — Multi-Select Migration (v2 — fixed)
-- Tarih: 2026-07-21
--
-- Fix: DEFAULT değer önce kaldırılıyor, tip dönüşümü
-- yapıldıktan sonra array formatında tekrar ekleniyor.
-- ═══════════════════════════════════════════════════

-- 1) CHECK constraint'leri kaldır
ALTER TABLE public.user_stats
  DROP CONSTRAINT IF EXISTS user_stats_primary_goal_check;

ALTER TABLE public.user_stats
  DROP CONSTRAINT IF EXISTS user_stats_equipment_check;

-- 2) DEFAULT değerleri kaldır (cast hatası önlenir)
ALTER TABLE public.user_stats
  ALTER COLUMN primary_goal DROP DEFAULT;

ALTER TABLE public.user_stats
  ALTER COLUMN equipment DROP DEFAULT;

-- 3) primary_goal: TEXT → TEXT[] (NULL-safe dönüşüm)
ALTER TABLE public.user_stats
  ALTER COLUMN primary_goal TYPE TEXT[]
  USING CASE
    WHEN primary_goal IS NULL THEN '{}'::TEXT[]
    ELSE ARRAY[primary_goal]
  END;

-- 4) equipment: TEXT → TEXT[] (NULL-safe dönüşüm)
ALTER TABLE public.user_stats
  ALTER COLUMN equipment TYPE TEXT[]
  USING CASE
    WHEN equipment IS NULL THEN '{}'::TEXT[]
    ELSE ARRAY[equipment]
  END;

-- 5) Yeni DEFAULT değerleri (array formatında) ekle
ALTER TABLE public.user_stats
  ALTER COLUMN primary_goal SET DEFAULT ARRAY['general_fitness']::TEXT[];

ALTER TABLE public.user_stats
  ALTER COLUMN equipment SET DEFAULT ARRAY['gym']::TEXT[];
