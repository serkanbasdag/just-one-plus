-- ─────────────────────────────────────────────────────
-- Just One+ — Exercise Reports RLS Fix
-- Demo kullanıcılar (auth session olmayan) için anon insert izni.
-- user_id artık NULL olabilir (demo mode).
-- ─────────────────────────────────────────────────────

-- ── user_id NULL yapılabilir (demo mode) ──
ALTER TABLE exercise_reports ALTER COLUMN user_id DROP NOT NULL;

-- ── Foreign key kısıtlamasını kaldır (demo UUID auth.users'da yok) ──
-- Varsa eski FK'yı düşür, yoksa devam et
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE constraint_name = 'exercise_reports_user_id_fkey'
      AND table_name = 'exercise_reports'
  ) THEN
    ALTER TABLE exercise_reports DROP CONSTRAINT exercise_reports_user_id_fkey;
  END IF;
END
$$;

-- ── Yeni Policy: Anon/demo kullanıcılar da insert yapabilir ──
DO $$
BEGIN
  -- Eski strict policy'yi düşür
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE tablename = 'exercise_reports'
      AND policyname = 'exercise_reports_user_insert_only'
  ) THEN
    DROP POLICY exercise_reports_user_insert_only ON exercise_reports;
  END IF;
END
$$;

-- Yeni esnek policy: authenticated VEYA anon insert yapabilir
CREATE POLICY exercise_reports_flexible_insert
  ON exercise_reports
  FOR INSERT
  TO authenticated, anon
  WITH CHECK (true);

-- ── Spam korumasını güncelle: user_id NULL olabilir ──
-- Eski unique index'i düşür
DROP INDEX IF EXISTS idx_unique_daily_report;

-- Yeni index: user_id NULL ise spam koruması atlanır
CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_daily_report
  ON exercise_reports (user_id, exercise_id, to_utc_date(created_at))
  WHERE user_id IS NOT NULL;

COMMENT ON POLICY exercise_reports_flexible_insert ON exercise_reports IS
  'Demo + authenticated kullanıcılar insert yapabilir. Production''da anon role kaldırılacak.';
