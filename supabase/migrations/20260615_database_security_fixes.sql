-- ─────────────────────────────────────────────────────
-- Just One+ — Database Security Advisory Fixes
-- Migration: 20260615_database_security_fixes
-- Resolves errors and warnings from Supabase Security Advisor.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1) VIEWS: SECURITY INVOKER & PERMISSIONS
-- ══════════════════════════════════════════════════════

-- Alter views to use security_invoker = true (PostgreSQL 15+)
-- This ensures that views respect RLS of the querying user.
ALTER VIEW public.exercise_reports_with_user SET (security_invoker = true);
ALTER VIEW public.admin_members_view SET (security_invoker = true);
ALTER VIEW public.equipment_with_counts SET (security_invoker = true);
ALTER VIEW public.activity_logs_view SET (security_invoker = true);

-- Revoke all access to the admin members view from PUBLIC, anon, and authenticated roles
-- (Only service_role or admin/postgres can view this information)
REVOKE ALL ON public.admin_members_view FROM public, anon, authenticated;

-- ══════════════════════════════════════════════════════
-- 2) TABLES: ENABLE RLS ON LOOKUP TABLES
-- ══════════════════════════════════════════════════════

-- Enable RLS
ALTER TABLE public.exercises ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.muscle_aliases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

-- Add safe SELECT policies (Read-only for public access)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'exercises' AND policyname = 'Allow read access to exercises'
  ) THEN
    CREATE POLICY "Allow read access to exercises" ON public.exercises
      FOR SELECT TO public USING (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'muscle_aliases' AND policyname = 'Allow read access to muscle_aliases'
  ) THEN
    CREATE POLICY "Allow read access to muscle_aliases" ON public.muscle_aliases
      FOR SELECT TO public USING (true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'app_settings' AND policyname = 'Allow read access to app_settings'
  ) THEN
    CREATE POLICY "Allow read access to app_settings" ON public.app_settings
      FOR SELECT TO public USING (true);
  END IF;
END $$;

-- ══════════════════════════════════════════════════════
-- 3) RLS POLİTİKALARI: PERMISSIVE WRITE POLICIES
-- ══════════════════════════════════════════════════════

-- equipment: Drop full access policy and replace with select-only
DROP POLICY IF EXISTS "Allow full access to equipment" ON public.equipment;
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'equipment' AND policyname = 'Allow read access to equipment'
  ) THEN
    CREATE POLICY "Allow read access to equipment" ON public.equipment
      FOR SELECT TO public USING (true);
  END IF;
END $$;

-- featured_contents: Drop permissive write policies (SELECT is managed by featured_contents_public_read)
DROP POLICY IF EXISTS featured_contents_public_delete ON public.featured_contents;
DROP POLICY IF EXISTS featured_contents_public_insert ON public.featured_contents;
DROP POLICY IF EXISTS featured_contents_public_update ON public.featured_contents;

-- workouts: Drop permissive write policies and create SELECT policy
DROP POLICY IF EXISTS workouts_public_delete ON public.workouts;
DROP POLICY IF EXISTS workouts_public_insert ON public.workouts;
DROP POLICY IF EXISTS workouts_public_update ON public.workouts;
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'workouts' AND policyname = 'Allow read access to workouts'
  ) THEN
    CREATE POLICY "Allow read access to workouts" ON public.workouts
      FOR SELECT TO public USING (true);
  END IF;
END $$;

-- workout_exercises: Drop permissive write policies and create SELECT policy
DROP POLICY IF EXISTS workout_exercises_public_delete ON public.workout_exercises;
DROP POLICY IF EXISTS workout_exercises_public_insert ON public.workout_exercises;
DROP POLICY IF EXISTS workout_exercises_public_update ON public.workout_exercises;
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'workout_exercises' AND policyname = 'Allow read access to workout_exercises'
  ) THEN
    CREATE POLICY "Allow read access to workout_exercises" ON public.workout_exercises
      FOR SELECT TO public USING (true);
  END if;
END $$;

-- ══════════════════════════════════════════════════════
-- 4) STORAGE BUCKETS: PREVENT FILE LISTING
-- ══════════════════════════════════════════════════════

-- Remove public SELECT listing policies (Direct URL access still works without these policies)
DROP POLICY IF EXISTS featured_media_public_read ON storage.objects;
DROP POLICY IF EXISTS showcase_media_public_read ON storage.objects;

-- ══════════════════════════════════════════════════════
-- 5) FUNCTIONS: SET EXPLICIT SEARCH PATH
-- ══════════════════════════════════════════════════════

ALTER FUNCTION public.update_featured_contents_updated_at() SET search_path = public;
ALTER FUNCTION public.update_workouts_updated_at() SET search_path = public;
ALTER FUNCTION public.to_utc_date(ts TIMESTAMPTZ) SET search_path = public;
ALTER FUNCTION public.update_daily_metrics_updated_at() SET search_path = public;
ALTER FUNCTION public.update_updated_at_column() SET search_path = public;
ALTER FUNCTION public.get_profile_stats(p_user_id uuid) SET search_path = public;
ALTER FUNCTION public.get_leaderboard(p_period text, p_date text) SET search_path = public;
ALTER FUNCTION public.sync_water_to_daily_metrics() SET search_path = public;
ALTER FUNCTION public.get_water_report(p_user_id uuid) SET search_path = public;
ALTER FUNCTION public.update_user_daily_metrics(uuid, date) SET search_path = public;
ALTER FUNCTION public.trg_workout_sync_fn() SET search_path = public;
ALTER FUNCTION public.trg_timer_sync_fn() SET search_path = public;
ALTER FUNCTION public.update_assigned_workouts_updated_at() SET search_path = public;
ALTER FUNCTION public.mark_all_notifications_read() SET search_path = public;
ALTER FUNCTION public.get_user_streak(p_user_id uuid) SET search_path = public;
ALTER FUNCTION public.get_user_rank(p_user_id uuid, p_period text, p_date text) SET search_path = public;
ALTER FUNCTION public.get_activity_report(p_user_id uuid, p_date_from date, p_date_to date) SET search_path = public;
ALTER FUNCTION public.get_muscle_distribution(p_user_id uuid, p_date_from date, p_date_to date) SET search_path = public;
ALTER FUNCTION public.get_workout_heatmap(p_user_id uuid, p_year integer) SET search_path = public;
ALTER FUNCTION public.get_volume_trend(p_user_id uuid, p_date_from date, p_date_to date) SET search_path = public;
ALTER FUNCTION public.get_ranking_trend(p_user_id uuid, p_months integer) SET search_path = public;
ALTER FUNCTION public.process_scheduled_notifications() SET search_path = public;
ALTER FUNCTION public.trigger_push_notification() SET search_path = public;

-- ══════════════════════════════════════════════════════
-- 6) FUNCTIONS: RESTRICT EXECUTE PRIVILEGES
-- ══════════════════════════════════════════════════════

-- Revoke default execute from PUBLIC (which includes anon and authenticated)
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- Revoke explicit public/anon/authenticated execution on admin-only functions
REVOKE EXECUTE ON FUNCTION public.broadcast_notification(text, text, text, text, text, uuid) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.broadcast_notification(text, text, text, text, text, uuid, timestamp with time zone) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.estimate_audience_reach(text) FROM public, anon, authenticated;

-- Restrict user-specific RPCs to authenticated and service_role roles only
REVOKE EXECUTE ON FUNCTION public.get_activity_report(uuid, date, date) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_activity_report(uuid, date, date) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_leaderboard(text, text) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_leaderboard(text, text) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_muscle_distribution(uuid, date, date) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_muscle_distribution(uuid, date, date) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_profile_stats(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_profile_stats(uuid) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_ranking_trend(uuid, integer) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_ranking_trend(uuid, integer) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_user_rank(uuid, text, text) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_user_rank(uuid, text, text) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_user_streak(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_user_streak(uuid) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_water_report(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_water_report(uuid) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.to_utc_date(timestamptz) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.to_utc_date(timestamptz) TO authenticated, service_role;

-- Revoke execute on trigger functions (system internal execution only)
REVOKE EXECUTE ON FUNCTION public.update_featured_contents_updated_at() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_workouts_updated_at() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_daily_metrics_updated_at() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_updated_at_column() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.sync_water_to_daily_metrics() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_user_daily_metrics(uuid, date) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.trg_workout_sync_fn() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.trg_timer_sync_fn() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_assigned_workouts_updated_at() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.process_scheduled_notifications() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.trigger_push_notification() FROM public, anon, authenticated;

-- mark_all_notifications_read: authenticated kullanıcılar kendi bildirimlerini okundu işaretleyebilir
-- (SECURITY DEFINER ile auth.uid() kullanır, parametre almaz — güvenlidir)
GRANT EXECUTE ON FUNCTION public.mark_all_notifications_read() TO authenticated;

-- Explicitly ensure onboarding function is callable by anon
REVOKE EXECUTE ON FUNCTION public.check_email_exists(TEXT) FROM public;
GRANT EXECUTE ON FUNCTION public.check_email_exists(TEXT) TO anon, authenticated, service_role;
