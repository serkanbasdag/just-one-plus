-- ────────────────────────────────────────────────────────────────────────────
-- Migration: Soft-Delete Desteği — notifications tablosu
-- Tarih: 2026-06-24
--
-- Hard delete → Soft delete geçişi.
-- Cockpit batch istatistikleri silinen satırları kaybediyordu
-- çünkü fetchBatchStats() sadece mevcut satırları sayıyordu.
-- Artık silinen bildirimler deleted_at ile işaretlenecek,
-- kullanıcı sorguları deleted_at IS NULL filtresi ile çalışacak,
-- cockpit istatistikleri ise tüm satırları (silinmiş dahil) sayabilecek.
-- ────────────────────────────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════════════════════════════
-- 1. YENİ KOLON: deleted_at
-- ═══════════════════════════════════════════════════════════════════════════

ALTER TABLE public.notifications
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ DEFAULT NULL;

COMMENT ON COLUMN public.notifications.deleted_at
  IS 'Soft-delete timestamp. NULL = aktif bildirim. Dolu = kullanıcı tarafından silinmiş.';

-- ═══════════════════════════════════════════════════════════════════════════
-- 2. İNDEKSLER
-- ═══════════════════════════════════════════════════════════════════════════

-- Kullanıcı listesi sorguları: sadece silinmemiş bildirimler
-- (fetchNotifications, getUnreadCount gibi sorgular bu indeksi kullanır)
CREATE INDEX IF NOT EXISTS idx_notifications_user_active
  ON public.notifications (user_id, created_at DESC)
  WHERE deleted_at IS NULL;

-- Okunmamış sayısı: silinmemiş + okunmamış
-- (Mevcut idx_notifications_user_unread'i soft-delete farkında yapıyoruz)
DROP INDEX IF EXISTS idx_notifications_user_unread;
CREATE INDEX idx_notifications_user_unread
  ON public.notifications (user_id)
  WHERE is_read = FALSE AND deleted_at IS NULL;

-- Cockpit batch istatistikleri: batch_id ile sorgu (silinmiş dahil)
-- Mevcut idx_notifications_batch_id zaten var ve deleted_at filtresi
-- İÇERMEMELİ çünkü cockpit silinmiş satırları da saymalı.

-- ═══════════════════════════════════════════════════════════════════════════
-- 3. RLS POLİTİKALARI GÜNCELLEMESİ
-- ═══════════════════════════════════════════════════════════════════════════

-- SELECT: Kullanıcılar sadece kendi SİLİNMEMİŞ bildirimlerini görebilir
-- (Eski policy'yi drop edip yenisini oluşturuyoruz)
DROP POLICY IF EXISTS "Users can SELECT own notifications" ON public.notifications;
CREATE POLICY "Users can SELECT own notifications"
  ON public.notifications FOR SELECT
  USING (auth.uid() = user_id AND deleted_at IS NULL);

-- UPDATE: Kullanıcılar sadece kendi bildirimlerini güncelleyebilir
-- (is_read toggle + soft delete update)
-- Bu policy zaten doğru: auth.uid() = user_id.
-- deleted_at güncellemesi de UPDATE olduğu için mevcut policy kapsar.

-- DELETE: Artık hard delete'e izin vermiyoruz
-- Silme işlemi UPDATE ile deleted_at set edilerek yapılacak.
-- Eski DELETE policy'yi kaldırıyoruz.
DROP POLICY IF EXISTS "Users can DELETE own notifications" ON public.notifications;

-- ═══════════════════════════════════════════════════════════════════════════
-- 4. RPC FONKSİYONU GÜNCELLEMESİ — Toplu Okundu İşaretleme
-- ═══════════════════════════════════════════════════════════════════════════

-- Sadece silinmemiş bildirimleri okundu işaretle
CREATE OR REPLACE FUNCTION public.mark_all_notifications_read()
RETURNS void AS $$
  UPDATE public.notifications
  SET is_read = TRUE
  WHERE user_id = auth.uid()
    AND is_read = FALSE
    AND deleted_at IS NULL;
$$ LANGUAGE sql SECURITY DEFINER
SET search_path = public;
