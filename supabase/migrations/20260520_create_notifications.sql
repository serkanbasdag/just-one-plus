-- ─────────────────────────────────────────────────────
-- Just One+ — Bildirim Merkezi (Notification Center)
-- Tablo, indeksler, RLS politikaları ve yardımcı RPC.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. TABLO OLUŞTURMA
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.notifications (
  id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID        NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title         TEXT        NOT NULL,
  message       TEXT        NOT NULL,
  type          TEXT        NOT NULL DEFAULT 'system'
                CHECK (type IN ('system', 'workout', 'achievement', 'content', 'social', 'reminder')),
  action_route  TEXT,                         -- Deep link: '/assigned-workouts', '/ranking' vb.
  is_read       BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE  public.notifications IS 'Kullanıcı bildirimleri — Athletic Luxury Notification Center';
COMMENT ON COLUMN public.notifications.type IS 'system | workout | achievement | content | social | reminder';
COMMENT ON COLUMN public.notifications.action_route IS 'GoRouter deep link yolu (ör: /assigned-workouts)';


-- ══════════════════════════════════════════════════════
-- 2. İNDEKSLER
-- ══════════════════════════════════════════════════════

-- Okunmamış sayısı sorguları için partial index (sadece is_read = FALSE)
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread
  ON public.notifications (user_id)
  WHERE is_read = FALSE;

-- Listeleme (created_at DESC) sorguları için composite index
CREATE INDEX IF NOT EXISTS idx_notifications_user_created
  ON public.notifications (user_id, created_at DESC);


-- ══════════════════════════════════════════════════════
-- 3. ROW LEVEL SECURITY (RLS)
-- ══════════════════════════════════════════════════════

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- SELECT: Kullanıcılar sadece kendi bildirimlerini görebilir
CREATE POLICY "Users can SELECT own notifications"
  ON public.notifications FOR SELECT
  USING (auth.uid() = user_id);

-- UPDATE: Kullanıcılar sadece kendi bildirimlerini güncelleyebilir (is_read toggle)
CREATE POLICY "Users can UPDATE own notifications"
  ON public.notifications FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- DELETE: Kullanıcılar sadece kendi bildirimlerini silebilir
CREATE POLICY "Users can DELETE own notifications"
  ON public.notifications FOR DELETE
  USING (auth.uid() = user_id);

-- NOT: INSERT politikası KASITLI olarak yoktur.
-- Bildirim oluşturma işlemi yalnızca Supabase Edge Functions
-- veya service_role key ile yapılır. Kullanıcılar kendi
-- kendilerine bildirim oluşturamamalıdır.


-- ══════════════════════════════════════════════════════
-- 4. YARDIMCI RPC FONKSİYONU — Toplu Okundu İşaretleme
-- ══════════════════════════════════════════════════════

-- GÜVENLİK: Parametre almaz, auth.uid() kullanır.
-- Eski versiyon p_user_id parametresi alıyordu ve bu
-- kötü niyetli bir kullanıcının başkasının bildirimlerini
-- okundu yapmasına (RLS bypass) neden olabilirdi.
CREATE OR REPLACE FUNCTION public.mark_all_notifications_read()
RETURNS void AS $$
  UPDATE public.notifications
  SET is_read = TRUE
  WHERE user_id = auth.uid() AND is_read = FALSE;
$$ LANGUAGE sql SECURITY DEFINER;
