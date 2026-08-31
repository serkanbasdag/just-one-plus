-- ─────────────────────────────────────────────────────
-- Migration: Add Unit Preferences to Profiles
-- Just One+ — Global Birim Sistemi
--
-- weight_unit: 'kg' (varsayılan) veya 'lbs'
-- distance_unit: 'km' (varsayılan) veya 'mi'
--
-- Mevcut tüm kullanıcılar otomatik olarak Metrik varsayılanı alır.
-- ─────────────────────────────────────────────────────

-- ── Ağırlık birimi (kg / lbs) ──
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS weight_unit TEXT NOT NULL DEFAULT 'kg'
    CONSTRAINT chk_weight_unit CHECK (weight_unit IN ('kg', 'lbs'));

-- ── Mesafe birimi (km / mi) ──
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS distance_unit TEXT NOT NULL DEFAULT 'km'
    CONSTRAINT chk_distance_unit CHECK (distance_unit IN ('km', 'mi'));

-- ── Yorum ──
COMMENT ON COLUMN public.profiles.weight_unit IS 'Kullanıcının ağırlık birimi tercihi: kg veya lbs';
COMMENT ON COLUMN public.profiles.distance_unit IS 'Kullanıcının mesafe birimi tercihi: km veya mi';
