-- ─────────────────────────────────────────────────────────────────────────────
-- Just One+ — Security Remediation Phase 2.2: Communication, SMS & Cost Quotas Hardening
-- Migration: 20260825_security_phase2_2_fixes
-- Tarih: 2026-08-25
--
-- Kapsam:
-- 1. Anonim E-posta Kontrol RPC'lerine Hız Sınırı (Rate Limit / Throttling):
--    - check_rpc_rate_limit altyapısı ve rpc_rate_limits tablosu
--    - check_email_verified_status ve check_email_exists fonksiyonlarına IP bazlı kota
--
-- 2. Telefon Numarası Format Kısıtlaması (Madde 30 - SMS Pumping Koruması):
--    - profiles.phone_number kolonuna +90 format doğrulaması (CHECK constraint)
--
-- 3. Crash Logs Tablosu İçin Depolama Koruması (Madde 33 - Storage Bombing Koruması):
--    - app_crash_logs için BEFORE INSERT trigger'ı (mesaj boyutu sınırı ve flooding filtreleme)
-- ─────────────────────────────────────────────────────────────────────────────

-- ═════════════════════════════════════════════════════════════════════════════
-- A. ANONİM E-POSTA KONTROL RPC'LERİNE HIZ SINIRI (RATE LIMIT / THROTTLING)
-- ═════════════════════════════════════════════════════════════════════════════

-- 1) Rate Limit Takip Tablosu
CREATE TABLE IF NOT EXISTS public.rpc_rate_limits (
  ip_address   TEXT NOT NULL,
  endpoint     TEXT NOT NULL,
  window_start TIMESTAMPTZ NOT NULL DEFAULT now(),
  request_count INT NOT NULL DEFAULT 1,
  PRIMARY KEY (ip_address, endpoint)
);

ALTER TABLE public.rpc_rate_limits ENABLE ROW LEVEL SECURITY;
-- rpc_rate_limits tablosu dışarıdan SELECT/INSERT yapılamaz, sadece SECURITY DEFINER fonksiyon erişebilir

-- 2) Rate Limit Kontrol Fonksiyonu
CREATE OR REPLACE FUNCTION public.check_rpc_rate_limit(
  p_endpoint       TEXT,
  p_max_requests   INT DEFAULT 30,
  p_window_seconds INT DEFAULT 60
)
RETURNS BOOLEAN AS $$
DECLARE
  v_headers JSON;
  v_ip      TEXT;
  v_count   INT;
BEGIN
  -- service_role istekleri rate limit kontrolünden muaftır
  IF current_user = 'service_role' OR (current_setting('request.jwt.claim.role', true) = 'service_role') THEN
    RETURN TRUE;
  END IF;

  -- İstek başlıklarından istemci IP adresini güvenli şekilde al
  BEGIN
    v_headers := current_setting('request.headers', true)::JSON;
    v_ip := COALESCE(
      v_headers->>'cf-connecting-ip',
      v_headers->>'x-real-ip',
      split_part(v_headers->>'x-forwarded-for', ',', 1),
      'unknown'
    );
  EXCEPTION WHEN OTHERS THEN
    v_ip := 'unknown';
  END;

  -- IP tespit edilemediyse çağrıya izin ver
  IF v_ip = 'unknown' OR v_ip IS NULL THEN
    RETURN TRUE;
  END IF;

  -- 1 saatten eski kayıtları temizle (otomatik garbage collection)
  DELETE FROM public.rpc_rate_limits
  WHERE window_start < (now() - interval '1 hour');

  -- IP sayacını atomik olarak güncelle veya yeni sayaç başlat
  INSERT INTO public.rpc_rate_limits (ip_address, endpoint, window_start, request_count)
  VALUES (v_ip, p_endpoint, now(), 1)
  ON CONFLICT (ip_address, endpoint) DO UPDATE
  SET
    request_count = CASE
      WHEN rpc_rate_limits.window_start < (now() - (p_window_seconds || ' seconds')::interval)
      THEN 1
      ELSE rpc_rate_limits.request_count + 1
    END,
    window_start = CASE
      WHEN rpc_rate_limits.window_start < (now() - (p_window_seconds || ' seconds')::interval)
      THEN now()
      ELSE rpc_rate_limits.window_start
    END
  RETURNING request_count INTO v_count;

  -- Kota aşıldıysa hata fırlat (HTTP 429)
  IF v_count > p_max_requests THEN
    RAISE EXCEPTION 'Too many requests. Please wait a minute before trying again.'
      USING ERRCODE = '42901';
  END IF;

  RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

-- 3) check_email_verified_status RPC — Rate Limit Güncellemesi
CREATE OR REPLACE FUNCTION public.check_email_verified_status(email_to_check TEXT)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _confirmed_at TIMESTAMPTZ;
BEGIN
  -- Rate limit: 1 dakikada max 30 sorgu
  PERFORM public.check_rpc_rate_limit('check_email_verified_status', 30, 60);

  SELECT email_confirmed_at
    INTO _confirmed_at
    FROM auth.users
   WHERE email = lower(trim(email_to_check))
   LIMIT 1;

  IF NOT FOUND THEN
    RETURN 'not_found';
  END IF;

  IF _confirmed_at IS NULL THEN
    RETURN 'unverified';
  END IF;

  RETURN 'verified';
END;
$$;

REVOKE EXECUTE ON FUNCTION public.check_email_verified_status(TEXT) FROM public;
GRANT EXECUTE ON FUNCTION public.check_email_verified_status(TEXT) TO anon, authenticated, service_role;

-- 4) check_email_exists RPC — Rate Limit Güncellemesi
CREATE OR REPLACE FUNCTION public.check_email_exists(email_to_check TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Rate limit: 1 dakikada max 30 sorgu
  PERFORM public.check_rpc_rate_limit('check_email_exists', 30, 60);

  RETURN EXISTS (
    SELECT 1 FROM auth.users WHERE email = lower(trim(email_to_check))
  );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.check_email_exists(TEXT) FROM public;
GRANT EXECUTE ON FUNCTION public.check_email_exists(TEXT) TO anon, authenticated, service_role;


-- ═════════════════════════════════════════════════════════════════════════════
-- B. TELEFON NUMARASI FORMAT KISITLAMASI (MADDE 30 - SMS PUMPING KORUMASI)
-- ═════════════════════════════════════════════════════════════════════════════

ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS chk_profiles_phone_format;

ALTER TABLE public.profiles ADD CONSTRAINT chk_profiles_phone_format 
CHECK (phone_number IS NULL OR phone_number ~ '^\+90[0-9]{10}$');


-- ═════════════════════════════════════════════════════════════════════════════
-- C. CRASH LOGS TABLOSU DEPOLAMA KORUMASI (MADDE 33 - STORAGE BOMBING)
-- ═════════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_protect_crash_logs()
RETURNS TRIGGER AS $$
DECLARE
  v_recent_count INT;
BEGIN
  -- 1) Boyut sınırlaması: Dev boyutlu logların veritabanını şişirmesini engelle
  IF length(NEW.error_message) > 2000 THEN
    NEW.error_message := substring(NEW.error_message from 1 for 2000) || '... [TRUNCATED]';
  END IF;

  IF NEW.stack_trace IS NOT NULL AND length(NEW.stack_trace) > 4000 THEN
    NEW.stack_trace := substring(NEW.stack_trace from 1 for 4000) || '... [TRUNCATED]';
  END IF;

  -- 2) Flooding Koruması: Aynı hata son 1 dakikada 5'ten fazla geldiyse ekleme yapma (silent drop)
  IF current_user <> 'service_role' AND (current_setting('request.jwt.claim.role', true) IS DISTINCT FROM 'service_role') THEN
    SELECT COUNT(*)
    INTO v_recent_count
    FROM public.app_crash_logs
    WHERE created_at > (now() - interval '1 minute')
      AND (
        (user_id IS NULL AND NEW.user_id IS NULL) OR
        (user_id = NEW.user_id)
      )
      AND error_message = NEW.error_message;

    IF v_recent_count >= 5 THEN
      -- Depolama tasarrufu için mükerrer logu yut
      RETURN NULL;
    END IF;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;

DROP TRIGGER IF EXISTS trg_protect_crash_logs ON public.app_crash_logs;
CREATE TRIGGER trg_protect_crash_logs
BEFORE INSERT ON public.app_crash_logs
FOR EACH ROW
EXECUTE FUNCTION public.trg_protect_crash_logs();
