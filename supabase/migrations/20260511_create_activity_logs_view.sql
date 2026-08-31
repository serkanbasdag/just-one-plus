-- ─────────────────────────────────────────────────────
-- Just One+ — Activity Logs View (Birleşik Antrenman Günlüğü)
-- Migration: activity_logs_view
-- timer_sessions + workout_sessions → Normalize edilmiş UNION ALL VIEW.
-- RLS: Alt tabloların RLS politikaları otomatik uygulanır.
--
-- v2: rpe_level ve heart_rate_avg sütunları eklendi.
-- ─────────────────────────────────────────────────────

-- ═══════════════════════════════════════════════════
-- 1) activity_logs_view — Birleşik antrenman kaydı
-- ═══════════════════════════════════════════════════

-- Yeni sütun eklendiğinde REPLACE yetmez, önce DROP gerekir.
DROP VIEW IF EXISTS public.activity_logs_view;

CREATE VIEW public.activity_logs_view AS

-- ── Timer Sessions ──
SELECT
  id,
  user_id,
  'timer'::text                     AS activity_type,
  module_type                       AS activity_subtype,
  COALESCE(
    CASE module_type
      WHEN 'amrap'   THEN 'AMRAP'
      WHEN 'forTime' THEN 'For Time'
      WHEN 'emom'    THEN 'EMOM'
      WHEN 'tabata'  THEN 'Tabata'
    END,
    'Timer'
  )                                 AS display_name,
  total_duration_seconds,
  round_count                       AS primary_metric,
  0::double precision               AS total_volume,
  0                                 AS exercise_count,
  -- Tahmini kalori: (süre_dakika × 7 kcal)
  GREATEST(ROUND(total_duration_seconds / 60.0 * 7), 0)::int
                                    AS estimated_calories,
  config                            AS detail_data,
  round_logs                        AS detail_logs,
  NULL::text                        AS difficulty,
  NULL::text                        AS rpe_level,
  NULL::int                         AS heart_rate_avg,
  created_at                        AS completed_at,
  created_at

FROM public.timer_sessions

UNION ALL

-- ── Workout Sessions ──
SELECT
  id,
  user_id,
  'workout'::text                   AS activity_type,
  source_type                       AS activity_subtype,
  workout_name                      AS display_name,
  total_duration_seconds,
  completed_exercise_count          AS primary_metric,
  total_volume_kg                   AS total_volume,
  exercise_count,
  estimated_calories,
  exercise_results                  AS detail_data,
  exercises_data                    AS detail_logs,
  difficulty,
  rpe_level,
  heart_rate_avg,
  completed_at,
  created_at

FROM public.workout_sessions;
