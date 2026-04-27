-- ─────────────────────────────────────────────────────
-- Just One+ — Faz 12.1: Featured Contents Migration
-- Öne Çıkanlar (Featured Content) tablosu.
-- Idempotent: IF NOT EXISTS kullanır.
-- ─────────────────────────────────────────────────────

-- UUID extension'ı etkinleştir (zaten yoksa)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ── featured_contents tablosu ──
CREATE TABLE IF NOT EXISTS featured_contents (
  id            UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  title         TEXT          NOT NULL,
  content_type  TEXT          NOT NULL CHECK (content_type IN ('article', 'workout', 'external_link')),
  thumbnail_url TEXT          NOT NULL,
  duration_text TEXT          NOT NULL,
  target_id     UUID          NULL,
  external_url  TEXT          NULL,
  is_active     BOOLEAN       NOT NULL DEFAULT TRUE,
  order_index   INTEGER       NOT NULL DEFAULT 0,
  created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

-- ── Index: aktif ve sıralı kayıtlar için performans ──
CREATE INDEX IF NOT EXISTS idx_featured_contents_active_order
  ON featured_contents (is_active, order_index ASC);

-- ── Constraint: external_link ise external_url zorunlu ──
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'chk_external_url_required'
  ) THEN
    ALTER TABLE featured_contents
      ADD CONSTRAINT chk_external_url_required
      CHECK (
        content_type != 'external_link' OR external_url IS NOT NULL
      );
  END IF;
END
$$;

-- ── updated_at trigger fonksiyonu ──
CREATE OR REPLACE FUNCTION update_featured_contents_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ── Trigger oluştur (idempotent) ──
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger WHERE tgname = 'trg_featured_contents_updated_at'
  ) THEN
    CREATE TRIGGER trg_featured_contents_updated_at
      BEFORE UPDATE ON featured_contents
      FOR EACH ROW
      EXECUTE FUNCTION update_featured_contents_updated_at();
  END IF;
END
$$;

-- ── Row Level Security (RLS) ──
ALTER TABLE featured_contents ENABLE ROW LEVEL SECURITY;

-- Herkes okuyabilir (public read)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE tablename = 'featured_contents' AND policyname = 'featured_contents_public_read'
  ) THEN
    CREATE POLICY featured_contents_public_read
      ON featured_contents
      FOR SELECT
      USING (is_active = TRUE);
  END IF;
END
$$;

-- ── Seed Data — Başlangıç içerikleri ──
INSERT INTO featured_contents (id, title, content_type, thumbnail_url, duration_text, target_id, external_url, is_active, order_index)
VALUES
  (
    'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
    'Beslenmede Doğru Bilinen Yanlışlar',
    'article',
    'https://images.unsplash.com/photo-1490645935967-10de6ba17061?w=800',
    '5 dk okuma',
    NULL,
    NULL,
    TRUE,
    1
  ),
  (
    'b2c3d4e5-f6a7-8901-bcde-f12345678901',
    'Esneklik İçin 10 Dakikalık Rutin',
    'external_link',
    'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?w=800',
    '10 dk',
    NULL,
    'https://www.youtube.com/watch?v=example1',
    TRUE,
    2
  ),
  (
    'c3d4e5f6-a7b8-9012-cdef-123456789012',
    'Uyku Kaliteni Artırmanın 7 Yolu',
    'article',
    'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?w=800',
    '4 dk okuma',
    NULL,
    NULL,
    TRUE,
    3
  ),
  (
    'd4e5f6a7-b8c9-0123-defa-234567890123',
    'Tam Vücut HIIT Antrenmanı',
    'workout',
    'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800',
    'Orta Seviye',
    'e5f6a7b8-c9d0-1234-efab-345678901234',
    NULL,
    TRUE,
    4
  )
ON CONFLICT (id) DO NOTHING;

-- ── Yorum: Migration tamamlandı ──
COMMENT ON TABLE featured_contents IS 'Just One+ Öne Çıkanlar: Ana sayfadaki yatay kaydırılabilir içerik kartları.';
