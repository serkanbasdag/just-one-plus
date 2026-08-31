-- ────────────────────────────────────────────────────────────────────────────
-- Migration: Database Webhook Trigger — Push Notification
-- Tarih: 2026-06-30
--
-- notifications tablosuna INSERT yapıldığında send-push Edge Function'ı
-- tetikleyen Supabase Database Webhook (HTTP Request Trigger).
--
-- Gereksinimler:
--   1. supabase_functions.http_request() extension'ı aktif olmalı
--   2. send-push Edge Function deploy edilmiş olmalı
--   3. SUPABASE_URL ve SUPABASE_ANON_KEY environment'ta tanımlı olmalı
--
-- NOT: Bu trigger pg_net extension üzerinden HTTP POST yapar.
--      Supabase otomatik olarak Authorization header'ını ekler.
-- ────────────────────────────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════════════════════════════
-- 1. PG_NET EXTENSION — HTTP istekleri için gerekli
-- ═══════════════════════════════════════════════════════════════════════════

CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;

-- ═══════════════════════════════════════════════════════════════════════════
-- 2. TRIGGER FONKSİYONU — Webhook HTTP POST gönderici
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.notify_send_push()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _url         TEXT;
  _anon_key    TEXT;
  _payload     JSONB;
BEGIN
  -- ── Edge Function URL ──
  -- Supabase projesinin Edge Function endpoint'i.
  -- current_setting ile vault'tan veya config'ten alınabilir,
  -- burada sabit URL kullanıyoruz.
  _url := (
    SELECT decrypted_secret
    FROM vault.decrypted_secrets
    WHERE name = 'SUPABASE_URL'
    LIMIT 1
  );

  _anon_key := (
    SELECT decrypted_secret
    FROM vault.decrypted_secrets
    WHERE name = 'SUPABASE_ANON_KEY'
    LIMIT 1
  );

  -- Vault'ta değer yoksa doğrudan config'ten dene
  IF _url IS NULL THEN
    _url := current_setting('app.settings.supabase_url', TRUE);
  END IF;

  IF _anon_key IS NULL THEN
    _anon_key := current_setting('app.settings.supabase_anon_key', TRUE);
  END IF;

  -- URL hâlâ yoksa trigger'ı sessizce atla (hata fırlatma)
  IF _url IS NULL OR _anon_key IS NULL THEN
    RAISE WARNING '[send-push] SUPABASE_URL veya SUPABASE_ANON_KEY bulunamadı — bildirim gönderilmedi.';
    RETURN NEW;
  END IF;

  -- ── Webhook payload (Supabase standart formatı) ──
  _payload := jsonb_build_object(
    'type',   TG_OP,
    'table',  TG_TABLE_NAME,
    'schema', TG_TABLE_SCHEMA,
    'record', row_to_json(NEW)::JSONB
  );

  -- ── pg_net ile async HTTP POST ──
  PERFORM net.http_post(
    url     := _url || '/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer ' || _anon_key
    ),
    body    := _payload
  );

  RAISE LOG '[send-push] Webhook ateşlendi — notification_id=%, user_id=%',
    NEW.id, NEW.user_id;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.notify_send_push()
  IS 'notifications INSERT → send-push Edge Function HTTP webhook trigger fonksiyonu';

-- ═══════════════════════════════════════════════════════════════════════════
-- 3. TRIGGER — notifications tablosuna bağla
-- ═══════════════════════════════════════════════════════════════════════════

-- Önceki versiyon varsa temizle
DROP TRIGGER IF EXISTS trg_send_push_on_insert ON public.notifications;

-- Her INSERT'te Edge Function'ı tetikle
CREATE TRIGGER trg_send_push_on_insert
  AFTER INSERT ON public.notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_send_push();

COMMENT ON TRIGGER trg_send_push_on_insert ON public.notifications
  IS 'Yeni bildirim oluşturulduğunda send-push Edge Function webhook trigger';
