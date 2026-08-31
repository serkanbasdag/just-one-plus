-- ────────────────────────────────────────────────────────────────────────────
-- Migration: Soft-Delete RPC Fonksiyonu — notifications tablosu
-- Tarih: 2026-08-10
--
-- Sorun: Soft-delete UPDATE işlemi SELECT RLS policy'si ile çakışıyordu.
-- SELECT policy: auth.uid() = user_id AND deleted_at IS NULL
-- UPDATE deleted_at set edildikten sonra row görünmez oluyor,
-- PostgREST return=representation modunda boş sonuç dönüyor ve
-- postgrest-dart istemci exception fırlatıyordu.
--
-- Çözüm: SECURITY DEFINER RPC fonksiyonu — RLS'yi bypass eder,
-- auth.uid() ile güvenlidir (IDOR korumalı).
-- ────────────────────────────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════════════════════════════
-- 1. RPC FONKSİYONU: soft_delete_notification
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.soft_delete_notification(p_notification_id UUID)
RETURNS void AS $$
  UPDATE public.notifications
  SET deleted_at = NOW()
  WHERE id = p_notification_id
    AND user_id = auth.uid()
    AND deleted_at IS NULL;
$$ LANGUAGE sql SECURITY DEFINER
SET search_path = public;

COMMENT ON FUNCTION public.soft_delete_notification(UUID)
  IS 'Bildirimi soft-delete ile siler. SECURITY DEFINER — RLS bypass, auth.uid() ile IDOR korumalı.';

-- ═══════════════════════════════════════════════════════════════════════════
-- 2. YETKİLENDİRME
-- ═══════════════════════════════════════════════════════════════════════════

-- Sadece authenticated kullanıcılar çağırabilir
REVOKE EXECUTE ON FUNCTION public.soft_delete_notification(UUID) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.soft_delete_notification(UUID) TO authenticated, service_role;
