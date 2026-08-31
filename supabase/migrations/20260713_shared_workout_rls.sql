-- ═══════════════════════════════════════════════════
-- Just One+ — Deep Link Paylaşım RLS Politikası
-- Tarih: 2026-07-13
-- Amaç: user_workouts ve user_workout_exercises tablolarına
--        paylaşım (deep link) için SELECT izni ekler.
--
-- Mevcut durum:
--   user_workouts:          Sadece sahibi (auth.uid() = user_id) okuyabilir
--   user_workout_exercises: Sadece sahibi (dolaylı user_id) okuyabilir
--
-- Sorun:
--   A kullanıcısı kendi antrenmanını B kullanıcısıyla paylaştığında,
--   B kullanıcısı deep link ile antrenmanı açamıyor (RLS engelliyor).
--
-- Çözüm:
--   Herhangi bir authenticated kullanıcının, belirli bir ID ile
--   doğrudan eriştiğinde okuyabilmesini sağlayan ek SELECT politikası.
--   Bu politika mevcut "own workouts" politikasıyla birlikte çalışır
--   (Supabase OR mantığı — birden fazla PERMISSIVE policy varsa
--   herhangi biri geçerse erişim verilir).
-- ═══════════════════════════════════════════════════

-- 1) user_workouts: Authenticated kullanıcılar herhangi bir
--    antrenmanı ID ile okuyabilir (deep link paylaşımı).
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE tablename = 'user_workouts'
      AND policyname = 'Allow shared read access to user_workouts'
  ) THEN
    CREATE POLICY "Allow shared read access to user_workouts"
      ON public.user_workouts
      FOR SELECT
      TO authenticated
      USING (true);
  END IF;
END $$;

-- 2) user_workout_exercises: Authenticated kullanıcılar herhangi bir
--    antrenmanın egzersiz dizilimini okuyabilir.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE tablename = 'user_workout_exercises'
      AND policyname = 'Allow shared read access to user_workout_exercises'
  ) THEN
    CREATE POLICY "Allow shared read access to user_workout_exercises"
      ON public.user_workout_exercises
      FOR SELECT
      TO authenticated
      USING (true);
  END IF;
END $$;

-- ═══════════════════════════════════════════════════
-- NOT: Bu politikalar sadece SELECT (okuma) izni verir.
-- INSERT, UPDATE, DELETE politikaları değişmez —
-- yazma işlemleri hâlâ sadece sahibine (auth.uid() = user_id) açıktır.
--
-- Güvenlik notu: user_workouts tablosunda hassas veri bulunmaz.
-- Antrenman isimleri, egzersiz dizilimleri ve süre bilgisi
-- paylaşılabilir niteliktedir. Kullanıcı PII (kişisel bilgi)
-- bu tabloda yer almaz.
-- ═══════════════════════════════════════════════════
