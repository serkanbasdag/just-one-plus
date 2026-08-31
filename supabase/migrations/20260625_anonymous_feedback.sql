-- ═══════════════════════════════════════════════════
-- Just One+ — Anonymous Feedback Desteği
-- Tarih: 2025-06-25
-- Açıklama: Giriş yapmamış kullanıcıların da feedback
-- göndermesine olanak tanır.
--
-- Değişiklikler:
-- 1. beta_feedbacks.user_id → NULL olabilir
-- 2. Anonymous INSERT politikası (beta_feedbacks)
-- 3. Storage: anonymous klasörüne yükleme izni (storage.objects RLS)
-- ═══════════════════════════════════════════════════

-- ══════════════════════════════════════════════════════
-- 1. user_id sütununu nullable yap
-- ══════════════════════════════════════════════════════

ALTER TABLE public.beta_feedbacks
  ALTER COLUMN user_id DROP NOT NULL;

-- ══════════════════════════════════════════════════════
-- 2. Anonymous kullanıcılar için INSERT politikası
-- (anon role — Supabase anon key ile erişim)
-- ══════════════════════════════════════════════════════

CREATE POLICY "anon_insert_beta_feedbacks"
  ON public.beta_feedbacks
  FOR INSERT
  TO anon
  WITH CHECK (user_id IS NULL);

-- ══════════════════════════════════════════════════════
-- 3. Storage: anonymous klasörüne yükleme izni
-- storage.objects tablosu üzerinde RLS politikası
-- ══════════════════════════════════════════════════════

CREATE POLICY "anon_upload_beta_screenshots"
  ON storage.objects
  FOR INSERT
  TO anon
  WITH CHECK (
    bucket_id = 'beta_screenshots'
    AND (storage.foldername(name))[1] = 'anonymous'
  );
