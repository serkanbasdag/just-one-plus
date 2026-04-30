-- ─────────────────────────────────────────────────────
-- Just One+ — Exercise Reports Migration
-- Egzersiz Hata Bildirimleri tablosu.
-- Strict Insert-Only RLS + Günlük Spam Koruması.
-- Idempotent: IF NOT EXISTS kullanır.
-- ─────────────────────────────────────────────────────

-- ── exercise_reports tablosu ──
CREATE TABLE IF NOT EXISTS exercise_reports (
  id            UUID          PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID          NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  exercise_id   UUID          NOT NULL REFERENCES exercises (id) ON DELETE CASCADE,
  message       TEXT          NOT NULL,
  status        TEXT          NOT NULL DEFAULT 'pending',
  admin_notes   TEXT,
  created_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

-- ── Check Constraint: status değerleri ──
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'chk_exercise_reports_status'
  ) THEN
    ALTER TABLE exercise_reports
      ADD CONSTRAINT chk_exercise_reports_status
      CHECK (status IN ('pending', 'in_progress', 'resolved', 'rejected'));
  END IF;
END
$$;

-- ── Immutable helper: timestamptz → date (UTC bazlı) ──
-- PostgreSQL, timestamptz::date cast'ini IMMUTABLE saymaz (timezone'a bağlı).
-- Index expression'larda kullanabilmek için UTC'ye sabitleyen wrapper fonksiyon.
CREATE OR REPLACE FUNCTION to_utc_date(ts TIMESTAMPTZ)
RETURNS DATE
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
AS $$ SELECT (ts AT TIME ZONE 'UTC')::date $$;

-- ── Spam Koruması: Aynı kullanıcı + aynı egzersiz + aynı gün = 1 bildirim ──
CREATE UNIQUE INDEX IF NOT EXISTS idx_unique_daily_report
  ON exercise_reports (user_id, exercise_id, to_utc_date(created_at));

-- ── Row Level Security (RLS) ──
ALTER TABLE exercise_reports ENABLE ROW LEVEL SECURITY;

-- ── Policy: Strict Insert-Only (Mobil Kullanıcılar) ──
-- Kullanıcılar SADECE kendi user_id'leri ile kayıt ekleyebilir.
-- SELECT / UPDATE / DELETE yetkisi YOK.
-- Admin erişimi Service Role Key ile sağlanır (RLS bypass).
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE tablename = 'exercise_reports'
      AND policyname = 'exercise_reports_user_insert_only'
  ) THEN
    CREATE POLICY exercise_reports_user_insert_only
      ON exercise_reports
      FOR INSERT
      TO authenticated
      WITH CHECK (auth.uid() = user_id);
  END IF;
END
$$;

-- ── Index: status bazlı filtreleme performansı (Admin Cockpit) ──
CREATE INDEX IF NOT EXISTS idx_exercise_reports_status
  ON exercise_reports (status);

-- ── Index: exercise_id bazlı sorgular ──
CREATE INDEX IF NOT EXISTS idx_exercise_reports_exercise_id
  ON exercise_reports (exercise_id);

-- ── Yorum: Migration tamamlandı ──
COMMENT ON TABLE exercise_reports IS 'Just One+ Egzersiz Hata Bildirimleri: Kullanıcıların egzersizlerdeki hataları raporlaması için insert-only tablo.';
