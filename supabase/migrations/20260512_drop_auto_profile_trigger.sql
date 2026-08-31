-- ─────────────────────────────────────────────────────
-- Just One+ — Trigger Kaldırma & Çöp Veri Temizliği
-- Profil oluşturma artık trigger ile değil,
-- onboarding tamamlandığında uygulama tarafından yapılır.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. Otomatik profil oluşturma trigger'ını kaldır
-- ══════════════════════════════════════════════════════
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user();

-- ══════════════════════════════════════════════════════
-- 2. Yarım kalmış (çöp) test kayıtlarını temizle
-- first_name IS NULL = onboarding hiç başlamamış
-- ══════════════════════════════════════════════════════
DELETE FROM public.user_stats
WHERE user_id IN (
  SELECT id FROM public.profiles
  WHERE first_name IS NULL
    AND onboarding_completed = FALSE
);

DELETE FROM public.profiles
WHERE first_name IS NULL
  AND onboarding_completed = FALSE;

-- ══════════════════════════════════════════════════════
-- 3. RLS: INSERT politikalarını güncelle
-- Artık uygulama tarafından INSERT yapılacak
-- (trigger yerine). Mevcut politikalar yeterli.
-- ══════════════════════════════════════════════════════
-- Mevcut politikalar korunuyor:
-- "Users can insert own profile" → auth.uid() = id
-- "Users can insert own stats"  → auth.uid() = user_id
