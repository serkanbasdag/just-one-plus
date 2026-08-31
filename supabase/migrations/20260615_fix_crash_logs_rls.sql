-- ═══════════════════════════════════════════════════
-- Just One+ — Crash Logs RLS Fix
-- BUG: Authenticated kullanıcılar için user_id NULL olduğunda
-- INSERT reddediliyordu. Bu migration sorunu düzeltir.
-- ═══════════════════════════════════════════════════

-- Eski policy'yi kaldır
DROP POLICY IF EXISTS "Users can insert their own crash logs"
  ON public.app_crash_logs;

-- Yeni policy: Authenticated kullanıcılar kendi adlarına VEYA
-- user_id NULL olarak log yazabilir.
-- (Crash anında auth hazır olmayabilir → user_id NULL kalır)
CREATE POLICY "Users can insert crash logs"
  ON public.app_crash_logs
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id OR user_id IS NULL);
