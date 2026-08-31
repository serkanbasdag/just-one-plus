-- ─────────────────────────────────────────────────────────────────────────────
-- Just One+ — Security Remediation Phase 1.2: Strict Mobile & Supabase Hardening
-- Migration: 20260825_security_phase1_2
-- Tarih: 2026-08-25
--
-- Kapsam:
-- 1. Profiles Tablosu (PII & Yetki Koruması):
--    - Geniş erişimli veya güvensiz SELECT/UPDATE politikalarının kaldırılması
--    - Sadece kullanıcının kendi profilini okuma ve güncelleme politikaları (auth.uid() = id)
--    - Yetki yükseltmeyi (role escalation) engelleyen BEFORE UPDATE trigger'ı (prevent_profile_role_escalation)
--
-- 2. Data Scraping Koruması (Workouts & Device Tokens):
--    - user_workouts ve user_workout_exercises üzerindeki USING (true) açık politikaların kaldırılması
--    - Sadece antrenmanın sahibine (auth.uid() = user_id) izin veren RLS kuralları
--    - device_tokens tablosunda RLS aktivasyonu ve kullanıcı/anonim izolasyon kuralları
--
-- 3. Tehlikeli Gamification RPC Uçlarının Kilitlenmesi:
--    - upsert_effort_log ve check_and_update_quota RPC'lerinin authenticated, public ve anon'dan REVOKE edilmesi
-- ─────────────────────────────────────────────────────────────────────────────

-- ═════════════════════════════════════════════════════════════════════════════
-- A. PROFILES TABLOSU (PII & YETKİ KORUMASI)
-- ═════════════════════════════════════════════════════════════════════════════

-- 1) Eski / geniş kapsamlı politikaları temizle
DROP POLICY IF EXISTS "Authenticated users can view all profiles for leaderboard" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone." ON public.profiles;
DROP POLICY IF EXISTS "Allow read access to profiles" ON public.profiles;

-- 2) profiles için katı RLS politikaları
-- Sadece kaydın sahibi (auth.uid() = id) kendi verisini okuyabilir
CREATE POLICY "Users can view own profile"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

-- Sadece kaydın sahibi kendi profilini güncelleyebilir
CREATE POLICY "Users can update own profile"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- 3) Yetki Yükseltme Koruması (Prevent Role Escalation Trigger)
CREATE OR REPLACE FUNCTION public.prevent_profile_role_escalation()
RETURNS TRIGGER AS $$
BEGIN
  -- İsteği yapan veritabanı rolü service_role değilse, role ve is_beta_tester alanlarının değiştirilmesini engelle
  IF current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    NEW.role := OLD.role;
    NEW.is_beta_tester := OLD.is_beta_tester;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_prevent_profile_role_escalation ON public.profiles;
CREATE TRIGGER trg_prevent_profile_role_escalation
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.prevent_profile_role_escalation();


-- ═════════════════════════════════════════════════════════════════════════════
-- B. DATA SCRAPING KORUMASI (WORKOUTS & DEVICE TOKENS)
-- ═════════════════════════════════════════════════════════════════════════════

-- 1) user_workouts: Dışarıya açık (USING (true)) politikayı kaldır
DROP POLICY IF EXISTS "Allow shared read access to user_workouts" ON public.user_workouts;
DROP POLICY IF EXISTS "Users can SELECT own workouts" ON public.user_workouts;
DROP POLICY IF EXISTS "Users can view own workouts" ON public.user_workouts;

-- Sadece kendi antrenmanlarını okuma kuralı
CREATE POLICY "Users can view own workouts"
  ON public.user_workouts
  FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

-- 2) user_workout_exercises: Dışarıya açık (USING (true)) politikayı kaldır
DROP POLICY IF EXISTS "Allow shared read access to user_workout_exercises" ON public.user_workout_exercises;
DROP POLICY IF EXISTS "Users can SELECT own workout exercises" ON public.user_workout_exercises;
DROP POLICY IF EXISTS "Users can view own workout exercises" ON public.user_workout_exercises;

-- Sadece kendi antrenmanına bağlı egzersizleri okuma kuralı
CREATE POLICY "Users can view own workout exercises"
  ON public.user_workout_exercises
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.user_workouts
      WHERE user_workouts.id = user_workout_exercises.workout_id
        AND user_workouts.user_id = auth.uid()
    )
  );

-- 3) device_tokens: RLS Aktifleştirme ve İzolasyon
ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;

-- Eski politikaları temizle
DROP POLICY IF EXISTS "Users can manage own device tokens" ON public.device_tokens;
DROP POLICY IF EXISTS "Allow anonymous device token insertion" ON public.device_tokens;
DROP POLICY IF EXISTS "anon_insert_device_token" ON public.device_tokens;
DROP POLICY IF EXISTS "auth_insert_device_token" ON public.device_tokens;
DROP POLICY IF EXISTS "auth_update_device_token" ON public.device_tokens;
DROP POLICY IF EXISTS "service_role_full_access" ON public.device_tokens;

-- Giriş yapmış kullanıcılar sadece kendi token'larını yönetebilir (SELECT, INSERT, UPDATE, DELETE)
CREATE POLICY "Users can manage own device tokens"
  ON public.device_tokens
  FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Anonim kullanıcılar sadece user_id IS NULL şartıyla token ekleyebilir (INSERT)
CREATE POLICY "Allow anonymous device token insertion"
  ON public.device_tokens
  FOR INSERT
  TO anon
  WITH CHECK (user_id IS NULL);


-- ═════════════════════════════════════════════════════════════════════════════
-- C. TEHLİKELİ RPC UÇLARINI KİLİTLE
-- ═════════════════════════════════════════════════════════════════════════════

REVOKE EXECUTE ON FUNCTION public.upsert_effort_log FROM authenticated, public, anon;
REVOKE EXECUTE ON FUNCTION public.check_and_update_quota FROM authenticated, public, anon;
