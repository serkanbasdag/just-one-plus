-- ─────────────────────────────────────────────────────
-- Just One+ — Gamification Trigger Hotfix
-- Migration: fix_award_badge_boolean_error
--
-- BUG #1: award_badge() → v_awarded BOOLEAN ile
--         GET DIAGNOSTICS ROW_COUNT (integer) ataması
--         → ERROR 42883: operator does not exist: boolean > integer
--         → workout_sessions INSERT transaction ROLLBACK
--
-- BUG #2: check_streak_badges() → geçersiz UUID cast
--         → ERROR 22P02: invalid input syntax for type uuid
--
-- ETKİ: Her iki hata da trg_effort_on_workout trigger'ı
--        üzerinden workout_sessions INSERT'i tamamen engelliyor.
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- 1. FIX: award_badge — v_awarded BOOLEAN → v_rows_affected INT
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.award_badge(
  p_user_id  UUID,
  p_badge_id TEXT,
  p_metadata JSONB DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
  v_badge         RECORD;
  v_rows_affected INT := 0;    -- FIX: BOOLEAN → INT (ROW_COUNT integer döner)
  v_season_id     INT;
BEGIN
  -- Rozet tanımını al
  SELECT * INTO v_badge
  FROM public.badges
  WHERE id = p_badge_id AND is_active = TRUE;

  IF v_badge IS NULL THEN RETURN FALSE; END IF;

  -- Aktif sezonu al
  SELECT id INTO v_season_id FROM public.seasons WHERE is_active = TRUE LIMIT 1;

  -- Tekrarlanabilir rozetler season_id ile ayrılır
  IF v_badge.is_repeatable THEN
    INSERT INTO public.user_badges (user_id, badge_id, week_key, season_id, metadata)
    VALUES (
      p_user_id, p_badge_id,
      public.get_current_week_key(),
      v_season_id,
      p_metadata
    )
    ON CONFLICT (user_id, badge_id, season_id) DO NOTHING;
  ELSE
    INSERT INTO public.user_badges (user_id, badge_id, week_key, season_id, metadata)
    VALUES (
      p_user_id, p_badge_id,
      public.get_current_week_key(),
      v_season_id,
      p_metadata
    )
    ON CONFLICT (user_id, badge_id, season_id) DO NOTHING;
  END IF;

  GET DIAGNOSTICS v_rows_affected = ROW_COUNT;   -- FIX: INT = INT (tip uyumlu)

  -- Rozet kazanıldıysa bildirim gönder
  IF v_rows_affected > 0 THEN                    -- FIX: INT > INT (sorunsuz)
    INSERT INTO public.notifications (user_id, title, message, type, action_route)
    VALUES (
      p_user_id,
      '🏅 Yeni Rozet!',
      v_badge.display_name || ' rozetini kazandın! — ' || v_badge.description,
      'achievement',
      '/badges'
    );

    -- Rozet bonus puanı varsa effort log'a ekle
    IF v_badge.points_reward > 0 THEN
      PERFORM public.upsert_effort_log(
        p_user_id      := p_user_id,
        p_source_type  := 'streak', -- bonus puan kategorisi
        p_source_id    := gen_random_uuid(), -- unique ID
        p_effort_value := v_badge.points_reward,
        p_raw_data     := jsonb_build_object('badge_id', p_badge_id, 'bonus', TRUE)
      );
    END IF;
  END IF;

  RETURN v_rows_affected > 0;                    -- FIX: INT > INT → BOOLEAN (sorunsuz)
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 2. FIX: check_streak_badges — Geçersiz UUID cast → MD5 UUID
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.check_streak_badges(p_user_id UUID)
RETURNS VOID AS $$
DECLARE
  v_streak INT;
BEGIN
  -- Mevcut streak RPC'sini kullan
  SELECT current_streak INTO v_streak
  FROM public.get_user_streak(p_user_id);

  IF v_streak IS NULL THEN RETURN; END IF;

  IF v_streak >= 3 THEN
    PERFORM public.award_badge(p_user_id, 'streak_3');
  END IF;
  IF v_streak >= 7 THEN
    PERFORM public.award_badge(p_user_id, 'streak_7');
  END IF;
  IF v_streak >= 14 THEN
    PERFORM public.award_badge(p_user_id, 'streak_14');
  END IF;
  IF v_streak >= 30 THEN
    PERFORM public.award_badge(p_user_id, 'streak_30');
  END IF;
  IF v_streak >= 100 THEN
    PERFORM public.award_badge(p_user_id, 'streak_100');
  END IF;

  -- Seri bonus puanı (haftalık skora eklenir)
  IF v_streak > 0 THEN
    PERFORM public.upsert_effort_log(
      p_user_id      := p_user_id,
      p_source_type  := 'streak',
      -- FIX: Deterministik UUID — MD5 hash ile geçerli UUID formatı
      -- Aynı kullanıcı + aynı hafta = aynı UUID → idempotent upsert
      p_source_id    := CAST(MD5(p_user_id::TEXT || '-streak-' || public.get_current_week_key()) AS UUID),
      p_effort_value := public.calculate_effort_points('streak', p_exercise_count := v_streak),
      p_raw_data     := jsonb_build_object('streak_days', v_streak)
    );
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;
