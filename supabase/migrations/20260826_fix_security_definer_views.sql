-- ─────────────────────────────────────────────────────────────────────────────
-- Just One+ — Security Advisory Fix: SECURITY DEFINER Views
-- Migration: 20260826_fix_security_definer_views
-- Tarih: 2026-08-26
--
-- Supabase Advisor tarafından tespit edilen 2 CRITICAL güvenlik açığını kapatır:
--   1. View `public.user_performance_history` — SECURITY DEFINER
--   2. View `public.activity_logs_view`       — SECURITY DEFINER
--
-- Sorun:
--   SECURITY DEFINER modunda çalışan view'lar, view'ı oluşturan kullanıcının
--   (genellikle postgres/superuser) yetkileriyle sorgu çalıştırır.
--   Bu durum alt tablolardaki RLS politikalarını tamamen by-pass eder ve
--   yetkisiz veri erişimine (data leakage) yol açabilir.
--
-- Çözüm:
--   PostgreSQL 15+ 'security_invoker = true' seçeneği ile view'lar,
--   sorguyu çalıştıran kullanıcının (invoker) yetkileriyle çalışır.
--   Böylece alt tablolardaki RLS politikaları (auth.uid() = user_id) uygulanır.
--
-- Alt Tablo RLS Doğrulaması (Defence-in-Depth):
--   ✅ timer_sessions    → RLS ON, SELECT policy: auth.uid() = user_id
--   ✅ workout_sessions  → RLS ON, SELECT policy: auth.uid() = user_id
--   ✅ weekly_scores     → RLS ON, SELECT policy: auth.uid() = user_id
--
-- Flutter Uygulama Etkisi:
--   ✅ activity_logs_view  → Flutter zaten user_id filtresi ile sorgular
--                            (.eq('user_id', user.id)) — davranış değişmez.
--   ✅ user_performance_history → Flutter tarafında get_performance_history
--                            RPC kullanılır (auth.uid() ile korumalı) — etkilenmez.
--
-- NOT: activity_logs_view daha önce 20260615 migration'ında security_invoker=true
-- olarak ayarlanmıştı, ancak 20260730 migration'ında DROP VIEW + CREATE VIEW ile
-- yeniden oluşturulduğunda bu ayar kayboldu. Bu migration kalıcı olarak düzeltir.
-- ─────────────────────────────────────────────────────────────────────────────

-- ═════════════════════════════════════════════════════════════════════════════
-- 1. activity_logs_view → SECURITY INVOKER
-- ═════════════════════════════════════════════════════════════════════════════

-- Bu view timer_sessions ve workout_sessions tablolarını birleştirir.
-- Her iki tabloda da `auth.uid() = user_id` RLS politikası aktiftir.
-- SECURITY INVOKER ile bu politikalar artık view üzerinden de uygulanacaktır.

ALTER VIEW public.activity_logs_view SET (security_invoker = true);

-- ═════════════════════════════════════════════════════════════════════════════
-- 2. user_performance_history → SECURITY INVOKER
-- ═════════════════════════════════════════════════════════════════════════════

-- Bu view Supabase Dashboard'da mevcut ancak lokal migration'larda tanımlı değil.
-- DO bloğu ile güvenli şekilde kontrol edip ALTER edilir.
-- View mevcut değilse sessizce atlanır (idempotent).

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.views
    WHERE table_schema = 'public' AND table_name = 'user_performance_history'
  ) THEN
    EXECUTE 'ALTER VIEW public.user_performance_history SET (security_invoker = true)';
    RAISE NOTICE '✅ user_performance_history → security_invoker = true';
  ELSE
    RAISE NOTICE '⚠️ user_performance_history view bulunamadı — atlanıyor.';
  END IF;
END $$;

-- ═════════════════════════════════════════════════════════════════════════════
-- 3. DOĞRULAMA SORGUSU (migration çalıştırıldıktan sonra kontrol için)
-- ═════════════════════════════════════════════════════════════════════════════

-- Aşağıdaki sorguyu Supabase SQL Editor'da çalıştırarak sonucu doğrulayabilirsiniz:
--
--   SELECT viewname, pg_catalog.array_to_string(reloptions, ', ') AS options
--   FROM pg_views
--   JOIN pg_class ON pg_class.relname = pg_views.viewname
--   WHERE schemaname = 'public'
--     AND viewname IN ('activity_logs_view', 'user_performance_history')
--   ORDER BY viewname;
--
-- Beklenen çıktı:
--   activity_logs_view        | security_invoker=true
--   user_performance_history  | security_invoker=true
