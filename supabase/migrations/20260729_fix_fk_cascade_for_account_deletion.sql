-- ─────────────────────────────────────────────────────
-- Just One+ — FK CASCADE Migration
-- Hesap silme (delete_own_account) 409 Conflict düzeltmesi.
-- auth.users(id) referansı olan TÜM tablolarda
-- ON DELETE CASCADE eksikliğini giderir.
--
-- Tarih : 2026-07-29
-- Etki  : 18 tablo
-- ─────────────────────────────────────────────────────

BEGIN;

-- ═══════════════════════════════════════════════════════
-- 1. workout_sessions
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.workout_sessions
  DROP CONSTRAINT IF EXISTS workout_sessions_user_id_fkey;

ALTER TABLE public.workout_sessions
  ADD CONSTRAINT workout_sessions_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 2. daily_user_metrics
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.daily_user_metrics
  DROP CONSTRAINT IF EXISTS daily_user_metrics_user_id_fkey;

ALTER TABLE public.daily_user_metrics
  ADD CONSTRAINT daily_user_metrics_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 3. user_measurements
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.user_measurements
  DROP CONSTRAINT IF EXISTS user_measurements_user_id_fkey;

ALTER TABLE public.user_measurements
  ADD CONSTRAINT user_measurements_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 4. leaderboard
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.leaderboard
  DROP CONSTRAINT IF EXISTS leaderboard_user_id_fkey;

ALTER TABLE public.leaderboard
  ADD CONSTRAINT leaderboard_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 5. user_streaks
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.user_streaks
  DROP CONSTRAINT IF EXISTS user_streaks_user_id_fkey;

ALTER TABLE public.user_streaks
  ADD CONSTRAINT user_streaks_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 6. monthly_user_ranking
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.monthly_user_ranking
  DROP CONSTRAINT IF EXISTS monthly_user_ranking_user_id_fkey;

ALTER TABLE public.monthly_user_ranking
  ADD CONSTRAINT monthly_user_ranking_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 7. water_consumption_logs
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.water_consumption_logs
  DROP CONSTRAINT IF EXISTS water_consumption_logs_user_id_fkey;

ALTER TABLE public.water_consumption_logs
  ADD CONSTRAINT water_consumption_logs_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 8. water_daily_goals
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.water_daily_goals
  DROP CONSTRAINT IF EXISTS water_daily_goals_user_id_fkey;

ALTER TABLE public.water_daily_goals
  ADD CONSTRAINT water_daily_goals_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 9. user_goals
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.user_goals
  DROP CONSTRAINT IF EXISTS user_goals_user_id_fkey;

ALTER TABLE public.user_goals
  ADD CONSTRAINT user_goals_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 10. smart_daily_summary
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.smart_daily_summary
  DROP CONSTRAINT IF EXISTS smart_daily_summary_user_id_fkey;

ALTER TABLE public.smart_daily_summary
  ADD CONSTRAINT smart_daily_summary_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 11. notifications
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS notifications_user_id_fkey;

ALTER TABLE public.notifications
  ADD CONSTRAINT notifications_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 12. user_workouts
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.user_workouts
  DROP CONSTRAINT IF EXISTS user_workouts_user_id_fkey;

ALTER TABLE public.user_workouts
  ADD CONSTRAINT user_workouts_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 13. timer_sessions
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.timer_sessions
  DROP CONSTRAINT IF EXISTS timer_sessions_user_id_fkey;

ALTER TABLE public.timer_sessions
  ADD CONSTRAINT timer_sessions_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 14. exercise_reports (sütun adı: reporter_id)
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.exercise_reports
  DROP CONSTRAINT IF EXISTS exercise_reports_reporter_id_fkey;

ALTER TABLE public.exercise_reports
  ADD CONSTRAINT exercise_reports_reporter_id_fkey
  FOREIGN KEY (reporter_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 15. app_crash_logs
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.app_crash_logs
  DROP CONSTRAINT IF EXISTS app_crash_logs_user_id_fkey;

ALTER TABLE public.app_crash_logs
  ADD CONSTRAINT app_crash_logs_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 16. beta_testers
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.beta_testers
  DROP CONSTRAINT IF EXISTS beta_testers_user_id_fkey;

ALTER TABLE public.beta_testers
  ADD CONSTRAINT beta_testers_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 17. beta_feedback
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.beta_feedback
  DROP CONSTRAINT IF EXISTS beta_feedback_user_id_fkey;

ALTER TABLE public.beta_feedback
  ADD CONSTRAINT beta_feedback_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ═══════════════════════════════════════════════════════
-- 18. anonymous_feedback (SET NULL — anonim veri korunur)
-- ═══════════════════════════════════════════════════════
ALTER TABLE public.anonymous_feedback
  DROP CONSTRAINT IF EXISTS anonymous_feedback_user_id_fkey;

ALTER TABLE public.anonymous_feedback
  ADD CONSTRAINT anonymous_feedback_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

COMMIT;
