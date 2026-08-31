-- ═══════════════════════════════════════════════════
-- Just One+ — App Crash Logs (Web Panel Analytics)
-- Uygulama çökme ve hata loglarını toplayan tablo.
-- RLS: Sadece INSERT (kullanıcı okuyamaz).
-- ═══════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.app_crash_logs (
  id            UUID DEFAULT gen_random_uuid() PRIMARY KEY,

  -- ── Kullanıcı Bilgileri ──
  user_id       UUID REFERENCES auth.users(id) ON DELETE SET NULL,

  -- ── Hata Detayları ──
  error_message TEXT NOT NULL,
  stack_trace   TEXT,
  error_source  TEXT NOT NULL DEFAULT 'unknown',
  -- Olası değerler:
  -- 'FlutterError'         → Widget tree hataları (render, layout, gesture)
  -- 'PlatformDispatcher'   → Platform seviyesi izole hatalar
  -- 'runZonedGuarded'      → Async zone hataları
  -- 'try-catch'            → Manuel yakalanan hatalar

  -- ── Uygulama Konteksti ──
  app_version   TEXT,            -- '1.0.0+1'
  build_number  TEXT,            -- '1'
  current_route TEXT,            -- '/workout-session', '/active-workout'

  -- ── Cihaz / OS Bilgileri ──
  device_model  TEXT,            -- 'iPhone 15 Pro', 'Pixel 8'
  os_name       TEXT,            -- 'iOS', 'Android'
  os_version    TEXT,            -- '17.5', '14'
  device_brand  TEXT,            -- 'Apple', 'Samsung'

  -- ── Severity & Metadata ──
  severity      TEXT NOT NULL DEFAULT 'error',
  -- Olası değerler: 'fatal', 'error', 'warning', 'info'
  extra_data    JSONB,           -- Ek bilgiler (state snapshot vb.)

  -- ── Zaman ──
  created_at    TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- ═══════════════════════════════════════════════════
-- İNDEKSLER — Web Panel sorgu performansı
-- ═══════════════════════════════════════════════════

-- Kullanıcıya göre filtreleme
CREATE INDEX IF NOT EXISTS idx_crash_logs_user_id
  ON public.app_crash_logs(user_id);

-- Zaman bazlı sıralama (son hatalar önce)
CREATE INDEX IF NOT EXISTS idx_crash_logs_created_at
  ON public.app_crash_logs(created_at DESC);

-- Severity filtrelemesi
CREATE INDEX IF NOT EXISTS idx_crash_logs_severity
  ON public.app_crash_logs(severity);

-- Route bazlı analiz (hangi ekranda en çok hata var?)
CREATE INDEX IF NOT EXISTS idx_crash_logs_route
  ON public.app_crash_logs(current_route);

-- OS bazlı analiz
CREATE INDEX IF NOT EXISTS idx_crash_logs_os
  ON public.app_crash_logs(os_name, os_version);

-- ═══════════════════════════════════════════════════
-- RLS — Sadece INSERT (Kullanıcı log okuyamaz)
-- Web Panel admin service_role ile okur.
-- ═══════════════════════════════════════════════════

ALTER TABLE public.app_crash_logs ENABLE ROW LEVEL SECURITY;

-- Authenticated kullanıcılar kendi adlarına log yazabilir
CREATE POLICY "Users can insert their own crash logs"
  ON public.app_crash_logs
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- Anonim kullanıcılar da log yazabilir (user_id NULL olabilir)
CREATE POLICY "Anonymous users can insert crash logs"
  ON public.app_crash_logs
  FOR INSERT
  TO anon
  WITH CHECK (user_id IS NULL);

-- ═══════════════════════════════════════════════════
-- YORUM: Web Panel Referans Sorguları
-- ═══════════════════════════════════════════════════
--
-- Son 24 saatteki hatalar (severity bazlı):
-- SELECT severity, COUNT(*) FROM app_crash_logs
-- WHERE created_at > now() - interval '24 hours'
-- GROUP BY severity ORDER BY count DESC;
--
-- En çok hata oluşan ekranlar:
-- SELECT current_route, COUNT(*) as crash_count
-- FROM app_crash_logs
-- WHERE created_at > now() - interval '7 days'
-- GROUP BY current_route ORDER BY crash_count DESC LIMIT 10;
--
-- OS dağılımı:
-- SELECT os_name, os_version, COUNT(*)
-- FROM app_crash_logs GROUP BY os_name, os_version
-- ORDER BY count DESC;
--
-- Belirli kullanıcının son 10 hatası:
-- SELECT * FROM app_crash_logs
-- WHERE user_id = '<uuid>' ORDER BY created_at DESC LIMIT 10;
