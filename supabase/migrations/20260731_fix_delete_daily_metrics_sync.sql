-- ─────────────────────────────────────────────────────
-- Just One+ — DELETE Sync Fix for daily_user_metrics
-- BUG: Workout/Timer silme sonrası daily_user_metrics
--      güncellenmiyor → Ana Sayfa grafiği eski veriyi gösteriyor.
--
-- KÖK NEDEN: trg_workout_sync_fn ve trg_timer_sync_fn
--            SADECE INSERT'te ateşleniyor, DELETE'te değil.
--
-- FIX: Trigger fonksiyonları DELETE'i de handle eder,
--      trigger tanımları AFTER INSERT OR DELETE olarak güncellenir.
--
-- Tarih : 2026-07-31
-- Etki  : 2 trigger fonksiyonu + 2 trigger tanımı
-- ─────────────────────────────────────────────────────

BEGIN;

-- ═══════════════════════════════════════════════════════
-- 1. trg_workout_sync_fn — DELETE desteği ekleniyor
-- ═══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_workout_sync_fn()
RETURNS TRIGGER AS $$
DECLARE
  v_user_id UUID;
  v_date    DATE;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date    := COALESCE(OLD.metric_date, CURRENT_DATE);
  ELSE
    v_user_id := NEW.user_id;
    v_date    := COALESCE(NEW.metric_date, CURRENT_DATE);
  END IF;

  PERFORM public.update_user_daily_metrics(v_user_id, v_date);

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger yeniden oluştur: INSERT + DELETE
DROP TRIGGER IF EXISTS trg_workout_sync_daily_metrics ON public.workout_sessions;

CREATE TRIGGER trg_workout_sync_daily_metrics
  AFTER INSERT OR DELETE ON public.workout_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_workout_sync_fn();


-- ═══════════════════════════════════════════════════════
-- 2. trg_timer_sync_fn — DELETE desteği ekleniyor
-- ═══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.trg_timer_sync_fn()
RETURNS TRIGGER AS $$
DECLARE
  v_user_id UUID;
  v_date    DATE;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date    := COALESCE(OLD.metric_date, CURRENT_DATE);
  ELSE
    v_user_id := NEW.user_id;
    v_date    := COALESCE(NEW.metric_date, CURRENT_DATE);
  END IF;

  PERFORM public.update_user_daily_metrics(v_user_id, v_date);

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger yeniden oluştur: INSERT + DELETE
DROP TRIGGER IF EXISTS trg_timer_sync_daily_metrics ON public.timer_sessions;

CREATE TRIGGER trg_timer_sync_daily_metrics
  AFTER INSERT OR DELETE ON public.timer_sessions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_timer_sync_fn();

COMMIT;
