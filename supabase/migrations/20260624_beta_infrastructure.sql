-- ─────────────────────────────────────────────────────
-- Just One+ — Beta Infrastructure Migration
-- Closed Beta (Kapalı Test) altyapısı için:
--   1. profiles → is_beta_tester sütunu
--   2. beta_feedbacks tablosu
--   3. beta_screenshots storage bucket + policies
--
-- Çalıştırma: Supabase Dashboard → SQL Editor → Run
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. PROFILES — is_beta_tester Sütunu
-- Beta tester'ları ayırmak için flag.
-- Default FALSE — admin panelinden TRUE yapılır.
-- ══════════════════════════════════════════════════════

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_beta_tester BOOLEAN NOT NULL DEFAULT FALSE;

-- Beta tester sorguları için index
CREATE INDEX IF NOT EXISTS idx_profiles_is_beta_tester
  ON public.profiles(is_beta_tester)
  WHERE is_beta_tester = TRUE;

-- ══════════════════════════════════════════════════════
-- 2. BETA_FEEDBACKS — Kullanıcı Geri Bildirim Tablosu
-- Uygulama içinden gönderilen hata raporları / feedback.
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.beta_feedbacks (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  message         TEXT NOT NULL,
  screenshot_path TEXT,                 -- Storage path (ör: userId/uuid.png), URL DEĞİL
  status          TEXT NOT NULL DEFAULT 'new'
                    CHECK (status IN ('new', 'in_progress', 'resolved', 'wont_fix', 'duplicate')),
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_beta_feedbacks_user_id
  ON public.beta_feedbacks(user_id);

CREATE INDEX IF NOT EXISTS idx_beta_feedbacks_status
  ON public.beta_feedbacks(status);

-- ══════════════════════════════════════════════════════
-- RLS POLİTİKALARI — beta_feedbacks
-- Kullanıcı kendi feedback'ini görebilir ve ekleyebilir.
-- Admin rolleri tüm feedback'leri görebilir.
-- ══════════════════════════════════════════════════════

ALTER TABLE public.beta_feedbacks ENABLE ROW LEVEL SECURITY;

-- Kullanıcı kendi feedback'lerini görür
CREATE POLICY "Users can view own feedbacks"
  ON public.beta_feedbacks FOR SELECT
  USING (auth.uid() = user_id);

-- Kullanıcı yeni feedback ekleyebilir
CREATE POLICY "Users can insert own feedbacks"
  ON public.beta_feedbacks FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Admin tüm feedback'leri görebilir
CREATE POLICY "Admins can view all feedbacks"
  ON public.beta_feedbacks FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- Admin feedback statüsünü güncelleyebilir
CREATE POLICY "Admins can update feedback status"
  ON public.beta_feedbacks FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- ══════════════════════════════════════════════════════
-- 3. BETA_SCREENSHOTS — Storage Bucket (PRIVATE)
-- Ekran görüntülerini saklamak için private bucket.
-- Signed URL ile güvenli erişim sağlanır.
--
-- NOT: Bu komut Supabase SQL Editor'da çalıştırılır.
-- Bucket zaten varsa hata vermez (IF NOT EXISTS).
-- ══════════════════════════════════════════════════════

INSERT INTO storage.buckets (id, name, public)
VALUES ('beta_screenshots', 'beta_screenshots', FALSE)
ON CONFLICT (id) DO NOTHING;

-- ══════════════════════════════════════════════════════
-- Storage RLS — beta_screenshots bucket
-- Giriş yapmış kullanıcılar kendi klasörlerine yükleyebilir.
-- Okuma: Sadece kendi dosyaları + admin tümünü görebilir.
-- ══════════════════════════════════════════════════════

-- Kullanıcı kendi klasörüne dosya yükleyebilir
-- Path formatı: userId/filename.png
CREATE POLICY "Users can upload own screenshots"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'beta_screenshots'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- Kullanıcı kendi dosyalarını okuyabilir
CREATE POLICY "Users can read own screenshots"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'beta_screenshots'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- Admin tüm screenshot'ları okuyabilir
CREATE POLICY "Admins can read all screenshots"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'beta_screenshots'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- ══════════════════════════════════════════════════════
-- SONUÇ
-- ══════════════════════════════════════════════════════
-- ✅ profiles.is_beta_tester sütunu eklendi
-- ✅ beta_feedbacks tablosu + RLS oluşturuldu
-- ✅ beta_screenshots private bucket + Storage RLS oluşturuldu
-- 
-- Sonraki adım: Supabase Dashboard → Authentication →
-- Beta tester kullanıcıların profiles.is_beta_tester = TRUE yapılması.
-- ══════════════════════════════════════════════════════
