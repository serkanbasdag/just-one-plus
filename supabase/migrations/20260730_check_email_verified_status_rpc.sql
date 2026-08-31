-- ─────────────────────────────────────────────────────
-- Just One+ — E-posta Doğrulama Durumu RPC
-- Kayıt akışında "hayalet kullanıcı" (unverified ghost) sorununu
-- çözmek için e-postanın varlığını VE doğrulanma durumunu kontrol eder.
--
-- SECURITY DEFINER: auth.users tablosuna direkt erişim gerektiği için
-- oluşturanın (superuser) yetkileriyle çalışır.
-- Sadece durum kodu döner — hassas bilgi sızdırmaz.
--
-- Dönüş değerleri:
--   'not_found'   → E-posta kayıtlı değil (yeni kayıt yapılabilir)
--   'unverified'  → Kayıtlı ama henüz doğrulanmamış (OTP tekrar gönderilebilir)
--   'verified'    → Kayıtlı ve doğrulanmış (giriş yapmalı)
-- ─────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.check_email_verified_status(email_to_check TEXT)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  _confirmed_at TIMESTAMPTZ;
BEGIN
  SELECT email_confirmed_at
    INTO _confirmed_at
    FROM auth.users
   WHERE email = lower(email_to_check)
   LIMIT 1;

  -- Kullanıcı bulunamadı
  IF NOT FOUND THEN
    RETURN 'not_found';
  END IF;

  -- Kullanıcı var ama e-posta doğrulanmamış
  IF _confirmed_at IS NULL THEN
    RETURN 'unverified';
  END IF;

  -- Kullanıcı var ve doğrulanmış
  RETURN 'verified';
END;
$$;

-- Anonim kullanıcılar da çağırabilmeli (kayıt öncesi kontrol)
REVOKE EXECUTE ON FUNCTION public.check_email_verified_status(TEXT) FROM public;
GRANT EXECUTE ON FUNCTION public.check_email_verified_status(TEXT) TO anon, authenticated, service_role;

-- ── Yorum ──
COMMENT ON FUNCTION public.check_email_verified_status(TEXT) IS
  'Kayıt akışında e-posta durumu kontrolü. not_found/unverified/verified döner. SECURITY DEFINER ile auth.users''a güvenli erişim sağlar.';
