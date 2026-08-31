-- ─────────────────────────────────────────────────────
-- Just One+ — Gamification Engine Extension
-- Migration: Yeni Kural Tipleri (condition_type)
--
-- YENİ KURALLAR (antrenman tetiklemeli):
--   • day_of_week         — Haftanın günü (ISODOW)
--   • total_volume        — Lifetime toplam volüm (kg)
--   • total_calories      — Lifetime toplam kalori (kcal)
--   • total_events        — Toplam etkinlik katılımı
--   • comeback_days       — Uzun aradan sonra geri dönüş
--   • night_workouts_week — Haftalık gece antrenman sayısı
--   • exact_date          — Belirli tarih (ay + gün)
--
-- YENİ RPC'LER (Flutter tetiklemeli):
--   • award_share_badge   — Paylaşım rozeti
--   • award_profile_badge — Profil tamamlama rozeti
--
-- GÜVENLİK:
--   Mevcut fonksiyon imzaları değişmiyor.
--   Yeni kurallar dinamik — badges tablosundan okunur.
--   Rozet seed INSERT'i bu migration'a DAHİL DEĞİLDİR.
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- 1. check_milestone_badges()
--    YENİ: total_volume, total_calories, total_events
--    Mevcut kurallar korunur (backward compat).
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.check_milestone_badges(
  p_user_id         UUID,
  p_calories        INT DEFAULT 0,
  p_volume_kg       DOUBLE PRECISION DEFAULT 0
)
RETURNS VOID AS $$
DECLARE
  v_total_workouts    BIGINT;
  v_lifetime_volume   NUMERIC := 0;
  v_lifetime_calories NUMERIC := 0;
  v_total_events      BIGINT  := 0;
  v_badge_rec         RECORD;
BEGIN
  -- ── Toplam antrenman sayısı (workout + timer) ──
  SELECT COUNT(*) INTO v_total_workouts
  FROM (
    SELECT id FROM public.workout_sessions
    WHERE user_id = p_user_id AND is_valid_for_streak = TRUE
    UNION ALL
    SELECT id FROM public.timer_sessions
    WHERE user_id = p_user_id AND total_duration_seconds >= 600
  ) combined;

  -- ── Mevcut hardcoded milestone rozetleri ──
  IF v_total_workouts >= 1 THEN
    PERFORM public.award_badge(p_user_id, 'first_workout');
  END IF;
  IF v_total_workouts >= 10 THEN
    PERFORM public.award_badge(p_user_id, 'workout_10');
  END IF;
  IF v_total_workouts >= 50 THEN
    PERFORM public.award_badge(p_user_id, 'workout_50');
  END IF;
  IF v_total_workouts >= 100 THEN
    PERFORM public.award_badge(p_user_id, 'workout_100');
  END IF;
  IF v_total_workouts >= 365 THEN
    PERFORM public.award_badge(p_user_id, 'workout_365');
  END IF;

  -- Tek seans kalori rozetleri
  IF p_calories >= 500 THEN
    PERFORM public.award_badge(p_user_id, 'calorie_500');
  END IF;
  IF p_calories >= 1000 THEN
    PERFORM public.award_badge(p_user_id, 'calorie_1000');
  END IF;

  -- Tek seans volüm rozetleri
  IF p_volume_kg >= 1000 THEN
    PERFORM public.award_badge(p_user_id, 'volume_1000');
  END IF;
  IF p_volume_kg >= 10000 THEN
    PERFORM public.award_badge(p_user_id, 'volume_10000');
  END IF;

  -- ══════════════════════════════════════════════════════
  -- YENİ DİNAMİK KURALLAR
  -- badges tablosundan condition_type ile taranır.
  -- Yeni rozet eklemek için sadece INSERT INTO badges yeterli.
  -- ══════════════════════════════════════════════════════

  -- ── total_volume: Kullanıcının tüm zamanlar toplam volümü ──
  SELECT COALESCE(SUM(total_volume_kg), 0)
  INTO v_lifetime_volume
  FROM public.workout_sessions
  WHERE user_id = p_user_id AND is_valid_for_streak = TRUE;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'total_volume' AND is_active = TRUE
  LOOP
    IF v_lifetime_volume >= (v_badge_rec.condition_value->>'kg')::NUMERIC THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('lifetime_volume_kg', ROUND(v_lifetime_volume, 1)));
    END IF;
  END LOOP;

  -- ── total_calories: Kullanıcının tüm zamanlar toplam kalorisi ──
  SELECT COALESCE(SUM(estimated_calories), 0)
  INTO v_lifetime_calories
  FROM public.workout_sessions
  WHERE user_id = p_user_id AND is_valid_for_streak = TRUE;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'total_calories' AND is_active = TRUE
  LOOP
    IF v_lifetime_calories >= (v_badge_rec.condition_value->>'kcal')::NUMERIC THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('lifetime_calories', ROUND(v_lifetime_calories, 0)));
    END IF;
  END LOOP;

  -- ── total_events: Kullanıcının toplam katıldığı etkinlik sayısı ──
  SELECT COUNT(*) INTO v_total_events
  FROM public.event_participants
  WHERE user_id = p_user_id;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'total_events' AND is_active = TRUE
  LOOP
    IF v_total_events >= (v_badge_rec.condition_value->>'count')::INT THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('total_events', v_total_events));
    END IF;
  END LOOP;

END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 2. check_and_award_badges()
--    YENİ: day_of_week, exact_date, comeback_days,
--          night_workouts_week
--    Mevcut çağrılar korunur (check_time/milestone/streak).
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.check_and_award_badges(
  p_user_id     UUID,
  p_source_type TEXT,     -- 'workout', 'timer'
  p_source_id   UUID
)
RETURNS VOID AS $$
DECLARE
  v_completed_at      TIMESTAMPTZ;
  v_calories          INT := 0;
  v_volume_kg         DOUBLE PRECISION := 0;
  -- Yeni kural değişkenleri
  v_dow               INT;
  v_month             INT;
  v_day_of_month      INT;
  v_prev_workout_at   TIMESTAMPTZ;
  v_gap_days          INT;
  v_night_count       BIGINT;
  v_after_hour        INT;
  v_required_count    INT;
  v_week_start        TIMESTAMPTZ;
  v_badge_rec         RECORD;
BEGIN
  -- ── Kaynak verisini al ──
  IF p_source_type = 'workout' THEN
    SELECT completed_at, COALESCE(estimated_calories, 0), COALESCE(total_volume_kg, 0)
    INTO v_completed_at, v_calories, v_volume_kg
    FROM public.workout_sessions
    WHERE id = p_source_id;
  ELSIF p_source_type = 'timer' THEN
    SELECT created_at, COALESCE(estimated_calories, 0), 0
    INTO v_completed_at, v_calories, v_volume_kg
    FROM public.timer_sessions
    WHERE id = p_source_id;
  ELSE
    RETURN;
  END IF;

  IF v_completed_at IS NULL THEN RETURN; END IF;

  -- ── Mevcut kategori bazlı rozet kontrolleri ──
  PERFORM public.check_time_badges(p_user_id, v_completed_at);
  PERFORM public.check_milestone_badges(p_user_id, v_calories, v_volume_kg);
  PERFORM public.check_streak_badges(p_user_id);

  -- ══════════════════════════════════════════════════════
  -- YENİ DİNAMİK KURALLAR
  -- ══════════════════════════════════════════════════════

  -- ── day_of_week: Haftanın günü bazlı rozetler ──
  -- ISODOW: 1=Pazartesi, 2=Salı, ... 7=Pazar
  v_dow := EXTRACT(ISODOW FROM v_completed_at AT TIME ZONE 'Europe/Istanbul')::INT;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'day_of_week' AND is_active = TRUE
  LOOP
    IF v_dow = (v_badge_rec.condition_value->>'day')::INT THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id);
    END IF;
  END LOOP;

  -- ── exact_date: Belirli tarih bazlı rozetler (ay + gün) ──
  -- Örn: Yılbaşı antrenmanı {"month": 1, "day": 1}
  v_month        := EXTRACT(MONTH FROM v_completed_at AT TIME ZONE 'Europe/Istanbul')::INT;
  v_day_of_month := EXTRACT(DAY   FROM v_completed_at AT TIME ZONE 'Europe/Istanbul')::INT;

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'exact_date' AND is_active = TRUE
  LOOP
    IF v_month = (v_badge_rec.condition_value->>'month')::INT
       AND v_day_of_month = (v_badge_rec.condition_value->>'day')::INT THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id);
    END IF;
  END LOOP;

  -- ── comeback_days: Uzun aradan sonra geri dönüş ──
  -- Son antrenman ile bu antrenman arasındaki gün farkı
  SELECT MAX(session_time) INTO v_prev_workout_at FROM (
    SELECT completed_at AS session_time
    FROM public.workout_sessions
    WHERE user_id = p_user_id AND id != p_source_id AND is_valid_for_streak = TRUE
    UNION ALL
    SELECT created_at AS session_time
    FROM public.timer_sessions
    WHERE user_id = p_user_id AND id != p_source_id AND total_duration_seconds >= 600
  ) prev_sessions
  WHERE session_time < v_completed_at;

  IF v_prev_workout_at IS NOT NULL THEN
    v_gap_days := EXTRACT(EPOCH FROM (v_completed_at - v_prev_workout_at))::INT / 86400;

    FOR v_badge_rec IN
      SELECT id, condition_value FROM public.badges
      WHERE condition_type = 'comeback_days' AND is_active = TRUE
    LOOP
      IF v_gap_days >= (v_badge_rec.condition_value->>'days')::INT THEN
        PERFORM public.award_badge(p_user_id, v_badge_rec.id,
          jsonb_build_object('gap_days', v_gap_days));
      END IF;
    END LOOP;
  END IF;

  -- ── night_workouts_week: Bu hafta gece antrenman sayısı ──
  -- Örn: {"count": 3, "after_hour": 23}
  v_week_start := date_trunc('week', v_completed_at AT TIME ZONE 'Europe/Istanbul');

  FOR v_badge_rec IN
    SELECT id, condition_value FROM public.badges
    WHERE condition_type = 'night_workouts_week' AND is_active = TRUE
  LOOP
    v_after_hour     := COALESCE((v_badge_rec.condition_value->>'after_hour')::INT, 23);
    v_required_count := COALESCE((v_badge_rec.condition_value->>'count')::INT, 3);

    SELECT COUNT(*) INTO v_night_count FROM (
      SELECT id FROM public.workout_sessions
      WHERE user_id = p_user_id
        AND is_valid_for_streak = TRUE
        AND EXTRACT(HOUR FROM completed_at AT TIME ZONE 'Europe/Istanbul') >= v_after_hour
        AND (completed_at AT TIME ZONE 'Europe/Istanbul') >= v_week_start
      UNION ALL
      SELECT id FROM public.timer_sessions
      WHERE user_id = p_user_id
        AND total_duration_seconds >= 600
        AND EXTRACT(HOUR FROM created_at AT TIME ZONE 'Europe/Istanbul') >= v_after_hour
        AND (created_at AT TIME ZONE 'Europe/Istanbul') >= v_week_start
    ) night_sessions;

    IF v_night_count >= v_required_count THEN
      PERFORM public.award_badge(p_user_id, v_badge_rec.id,
        jsonb_build_object('night_count', v_night_count, 'week_start', v_week_start::TEXT));
    END IF;
  END LOOP;

END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 3. award_share_badge() — Paylaşım Rozeti RPC
--
-- Flutter'dan çağrılır:
--   await supabase.rpc('award_share_badge');
--
-- badges tablosunda condition_type = 'share_content'
-- olan tüm aktif rozetleri kontrol eder.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.award_share_badge(
  p_user_id UUID DEFAULT auth.uid()
)
RETURNS BOOLEAN AS $$
DECLARE
  v_badge_rec   RECORD;
  v_any_awarded BOOLEAN := FALSE;
BEGIN
  -- Güvenlik: Sadece kendi rozetini tetikleyebilir
  IF p_user_id IS NULL OR p_user_id != auth.uid() THEN
    RAISE EXCEPTION 'Yetkisiz erişim: Sadece kendi rozet kontrolünüzü tetikleyebilirsiniz.';
  END IF;

  FOR v_badge_rec IN
    SELECT id FROM public.badges
    WHERE condition_type = 'share_content' AND is_active = TRUE
  LOOP
    IF public.award_badge(p_user_id, v_badge_rec.id) THEN
      v_any_awarded := TRUE;
    END IF;
  END LOOP;

  RETURN v_any_awarded;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 4. award_profile_badge() — Profil Tamamlama Rozeti RPC
--
-- Flutter'dan çağrılır:
--   await supabase.rpc('award_profile_badge');
--
-- Profil bilgileri (ad, soyad, doğum tarihi, cinsiyet,
-- boy, kilo) tamamlandığında rozet verir.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.award_profile_badge(
  p_user_id UUID DEFAULT auth.uid()
)
RETURNS BOOLEAN AS $$
DECLARE
  v_profile_complete BOOLEAN := FALSE;
  v_badge_rec        RECORD;
  v_any_awarded      BOOLEAN := FALSE;
BEGIN
  -- Güvenlik: Sadece kendi rozetini tetikleyebilir
  IF p_user_id IS NULL OR p_user_id != auth.uid() THEN
    RAISE EXCEPTION 'Yetkisiz erişim: Sadece kendi rozet kontrolünüzü tetikleyebilirsiniz.';
  END IF;

  -- Profil tamamlanma kontrolü:
  -- profiles: first_name, last_name, date_of_birth, gender → NOT NULL ve boş değil
  -- user_stats: height_cm, weight_kg → NOT NULL ve > 0
  SELECT
    (p.first_name IS NOT NULL AND TRIM(p.first_name) != '') AND
    (p.last_name  IS NOT NULL AND TRIM(p.last_name)  != '') AND
    (p.date_of_birth IS NOT NULL) AND
    (p.gender IS NOT NULL) AND
    (us.height_cm IS NOT NULL AND us.height_cm > 0) AND
    (us.weight_kg IS NOT NULL AND us.weight_kg > 0)
  INTO v_profile_complete
  FROM public.profiles p
  LEFT JOIN public.user_stats us ON us.user_id = p.id
  WHERE p.id = p_user_id;

  -- Profil eksikse rozet verme
  IF NOT COALESCE(v_profile_complete, FALSE) THEN
    RETURN FALSE;
  END IF;

  -- condition_type = 'profile_complete' olan tüm aktif rozetleri kontrol et
  FOR v_badge_rec IN
    SELECT id FROM public.badges
    WHERE condition_type = 'profile_complete' AND is_active = TRUE
  LOOP
    IF public.award_badge(p_user_id, v_badge_rec.id) THEN
      v_any_awarded := TRUE;
    END IF;
  END LOOP;

  RETURN v_any_awarded;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 5. Güvenlik: Fonksiyon İzinleri
-- ══════════════════════════════════════════════════════

-- award_share_badge: authenticated kullanıcılar çağırabilir
REVOKE EXECUTE ON FUNCTION public.award_share_badge FROM public, anon;
GRANT EXECUTE ON FUNCTION public.award_share_badge TO authenticated, service_role;

-- award_profile_badge: authenticated kullanıcılar çağırabilir
REVOKE EXECUTE ON FUNCTION public.award_profile_badge FROM public, anon;
GRANT EXECUTE ON FUNCTION public.award_profile_badge TO authenticated, service_role;

-- Mevcut fonksiyonların izinleri (CREATE OR REPLACE ile yeniden oluşturulduğu için tekrar set et)
REVOKE EXECUTE ON FUNCTION public.check_milestone_badges FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_milestone_badges TO service_role;

REVOKE EXECUTE ON FUNCTION public.check_and_award_badges FROM public, anon;
GRANT EXECUTE ON FUNCTION public.check_and_award_badges TO service_role;
