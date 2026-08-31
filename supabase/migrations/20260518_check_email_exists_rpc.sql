-- ─────────────────────────────────────────────────────
-- Just One+ — E-posta Kontrolü RPC
-- Kayıt ekranında e-postanın zaten kayıtlı olup olmadığını
-- güvenli bir şekilde kontrol eder.
--
-- SECURITY DEFINER: auth.users tablosuna direkt SELECT yapmak
-- RLS tarafından engellendiği için, bu fonksiyon
-- oluşturanın (superuser) yetkileriyle çalışır.
-- Sadece boolean döner — email bilgisi sızdırmaz.
-- ─────────────────────────────────────────────────────

-- ── RPC: check_email_exists ──
CREATE OR REPLACE FUNCTION public.check_email_exists(email_to_check TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM auth.users WHERE email = lower(email_to_check)
  );
END;
$$;

-- Anonim kullanıcılar da çağırabilmeli (kayıt öncesi kontrol)
GRANT EXECUTE ON FUNCTION public.check_email_exists(TEXT) TO anon, authenticated;

-- ── Yorum ──
COMMENT ON FUNCTION public.check_email_exists(TEXT) IS
  'Kayıt akışında e-posta kontrolü. SECURITY DEFINER ile auth.users''a güvenli erişim sağlar.';
