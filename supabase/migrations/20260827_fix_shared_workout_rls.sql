-- ═══════════════════════════════════════════════════════════════════════════════
-- Just One+ — Shared Workout Deep Link RLS Fix
-- Migration: 20260827_fix_shared_workout_rls
-- Tarih: 2026-08-27
--
-- Sorun:
--   20260825_security_phase1_2 migrasyonu data scraping koruması kapsamında
--   user_workouts üzerindeki "Allow shared read access" USING(true) politikasını
--   kaldırdı. Bu, deep link ile paylaşılan antrenmanların başka kullanıcılar
--   tarafından görüntülenememesine ("Antrenman Bulunamadı") neden oldu.
--
-- Çözüm:
--   SECURITY DEFINER bir RPC fonksiyonu (get_shared_workout) ile:
--   - user_workouts tablosunun SELECT RLS'i sıkı kalır (scraping koruması)
--   - Sadece ID bilen authenticated kullanıcılar tek bir antrenmanı okuyabilir
--   - Profil bilgisi de aynı RPC içinden güvenle çekilir (profiles RLS bypass)
--   - Egzersiz dizilimi exercises tablosu ile join edilerek tek seferde döner
--
-- Güvenlik notları:
--   - Sadece authenticated kullanıcılar çağırabilir (anon/public REVOKE)
--   - Fonksiyon UUID parametresi alır (injection riski yok)
--   - Tablo bazlı RLS politikaları DEĞİŞMEZ
-- ═══════════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────────
-- get_shared_workout(p_workout_id UUID) → JSONB
--
-- Deep link paylaşım RPC'si. Fallback stratejisi:
--   1. workouts tablosu (template / admin antrenmanları)
--   2. user_workouts tablosu (kullanıcı oluşturmuş)
--
-- Dönen JSON yapısı:
-- {
--   "source":       "template" | "user_workout",
--   "workout":      { ... tablo satırı ... },
--   "exercises":    [ { ... egzersiz + exercises join ... } ],
--   "creator_role": "trainer" | "member" | ...,
--   "creator_name": "Ad Soyad" | null
-- }
-- ─────────────────────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_shared_workout(p_workout_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_workout    RECORD;
  v_exercises  JSONB;
  v_creator    RECORD;
BEGIN
  -- ── 0) Authenticated kullanıcı kontrolü ──
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501'; -- insufficient_privilege
  END IF;

  -- ── 1) Önce workouts tablosundan dene (template / admin) ──
  SELECT id, title, description, thumbnail_url, duration_minutes,
         level, category, goal, target_muscle_group
    INTO v_workout
    FROM public.workouts
   WHERE id = p_workout_id;

  IF v_workout.id IS NOT NULL THEN
    -- Template antrenman bulundu → egzersizleri workout_exercises'den çek
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id',            we.id,
        'workout_id',    we.workout_id,
        'exercise_id',   we.exercise_id,
        'item_type',     we.item_type,
        'sets',          we.sets,
        'reps',          we.reps,
        'weight_kg',     we.weight_kg,
        'rest_seconds',  we.rest_seconds,
        'order_index',   we.order_index,
        'entry_type',    we.entry_type,
        'primary_value', we.primary_value,
        'exercises',     CASE WHEN e.id IS NOT NULL
                           THEN jsonb_build_object(
                                  'id', e.id, 'name', e.name,
                                  'body_part', e.body_part, 'target', e.target,
                                  'equipment', e.equipment, 'gif_url', e.gif_url,
                                  'secondary_muscles', e.secondary_muscles,
                                  'instructions', e.instructions
                                )
                           ELSE NULL
                         END
      ) ORDER BY we.order_index
    ), '[]'::jsonb)
      INTO v_exercises
      FROM public.workout_exercises we
      LEFT JOIN public.exercises e ON e.id = we.exercise_id
     WHERE we.workout_id = p_workout_id;

    RETURN jsonb_build_object(
      'source',       'template',
      'workout',      jsonb_build_object(
                        'id',                 v_workout.id,
                        'title',              v_workout.title,
                        'description',        v_workout.description,
                        'thumbnail_url',      v_workout.thumbnail_url,
                        'duration_minutes',   v_workout.duration_minutes,
                        'level',              v_workout.level,
                        'category',           v_workout.category,
                        'goal',               v_workout.goal,
                        'target_muscle_group', v_workout.target_muscle_group
                      ),
      'exercises',    v_exercises,
      'creator_role', 'trainer',
      'creator_name', NULL
    );
  END IF;

  -- ── 2) Fallback: user_workouts tablosu ──
  SELECT id, user_id, name, description, workout_type, level,
         target_area, goal, category, duration_minutes, created_at
    INTO v_workout
    FROM public.user_workouts
   WHERE id = p_workout_id;

  IF v_workout.id IS NULL THEN
    -- Antrenman hiçbir tabloda bulunamadı
    RETURN NULL;
  END IF;

  -- Egzersizleri user_workout_exercises'den çek (exercises join dahil)
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id',            uwe.id,
      'workout_id',    uwe.workout_id,
      'exercise_id',   uwe.exercise_id,
      'item_type',     uwe.item_type,
      'sets',          uwe.sets,
      'reps',          uwe.reps,
      'weight_kg',     uwe.weight_kg,
      'rest_seconds',  uwe.rest_seconds,
      'order_index',   uwe.order_index,
      'entry_type',    uwe.entry_type,
      'primary_value', uwe.primary_value,
      'exercises',     CASE WHEN e.id IS NOT NULL
                         THEN jsonb_build_object(
                                'id', e.id, 'name', e.name,
                                'body_part', e.body_part, 'target', e.target,
                                'equipment', e.equipment, 'gif_url', e.gif_url,
                                'secondary_muscles', e.secondary_muscles,
                                'instructions', e.instructions
                              )
                         ELSE NULL
                       END
    ) ORDER BY uwe.order_index
  ), '[]'::jsonb)
    INTO v_exercises
    FROM public.user_workout_exercises uwe
    LEFT JOIN public.exercises e ON e.id = uwe.exercise_id
   WHERE uwe.workout_id = p_workout_id;

  -- ── 3) Oluşturanın profil bilgisini çek ──
  SELECT role, first_name, last_name
    INTO v_creator
    FROM public.profiles
   WHERE id = v_workout.user_id;

  RETURN jsonb_build_object(
    'source',       'user_workout',
    'workout',      jsonb_build_object(
                      'id',               v_workout.id,
                      'title',            v_workout.name,         -- user_workouts 'name' kullanır
                      'description',      v_workout.description,
                      'thumbnail_url',    NULL,                   -- user_workouts'ta thumbnail yok
                      'duration_minutes', v_workout.duration_minutes,
                      'level',            v_workout.level,
                      'category',         v_workout.category,
                      'goal',             v_workout.goal,
                      'target_muscle_group', CASE
                                               WHEN v_workout.target_area IS NOT NULL
                                               THEN array_to_string(v_workout.target_area, ', ')
                                               ELSE NULL
                                             END
                    ),
    'exercises',    v_exercises,
    'creator_role', COALESCE(v_creator.role, 'member'),
    'creator_name', NULLIF(TRIM(
                      COALESCE(v_creator.first_name, '') || ' ' ||
                      COALESCE(v_creator.last_name, '')
                    ), '')
  );
END;
$$;

-- ── Yetki Ayarları ──
-- Sadece authenticated kullanıcılar çağırabilir
REVOKE EXECUTE ON FUNCTION public.get_shared_workout(UUID) FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.get_shared_workout(UUID) TO authenticated, service_role;
