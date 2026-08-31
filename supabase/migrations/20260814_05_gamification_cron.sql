-- ─────────────────────────────────────────────────────
-- Just One+ — Premium Lig & Oyunlaştırma Ekosistemi
-- Migration 5/5: Cron Jobs — Haftalık Lig Döngüsü,
-- Günlük Decay, Sezonluk Sıfırlama
--
-- Gereksinimler:
--   • pg_cron extension (Supabase'de varsayılan aktif)
--   • Tüm zamanlar UTC → Europe/Istanbul dönüşümü
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- pg_cron extension (idempotent)
-- ══════════════════════════════════════════════════════

CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA cron;


-- ══════════════════════════════════════════════════════
-- 1. distribute_users_to_cohorts()
-- Belirli bir ligdeki kullanıcıları 100 kişilik odalara dağıtır.
-- Rastgele dağıtım — her hafta taze rakipler.
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.distribute_users_to_cohorts(
  p_league_id  SMALLINT,
  p_week_key   TEXT,
  p_season_id  INT
)
RETURNS INT AS $$
DECLARE
  v_user_ids    UUID[];
  v_total       INT;
  v_cohort_count INT;
  v_cohort_id   UUID;
  v_start_idx   INT;
  v_end_idx     INT;
  v_member_count INT;
BEGIN
  -- Bu ligdeki kullanıcıları rastgele sırala
  SELECT ARRAY_AGG(lm.user_id ORDER BY random())
  INTO v_user_ids
  FROM public.league_memberships lm
  WHERE lm.league_id = p_league_id
    AND lm.week_key = p_week_key
    AND lm.cohort_id IS NULL;

  IF v_user_ids IS NULL OR array_length(v_user_ids, 1) IS NULL THEN
    RETURN 0;
  END IF;

  v_total := array_length(v_user_ids, 1);
  v_cohort_count := CEIL(v_total::NUMERIC / 100);

  FOR i IN 1..v_cohort_count LOOP
    v_start_idx := (i - 1) * 100 + 1;
    v_end_idx := LEAST(i * 100, v_total);
    v_member_count := v_end_idx - v_start_idx + 1;

    -- Cohort oluştur
    INSERT INTO public.league_cohorts (league_id, week_key, season_id, cohort_index, member_count)
    VALUES (p_league_id, p_week_key, p_season_id, i, v_member_count)
    RETURNING id INTO v_cohort_id;

    -- Kullanıcıları bu cohort'a ata
    FOR j IN v_start_idx..v_end_idx LOOP
      UPDATE public.league_memberships
      SET cohort_id = v_cohort_id
      WHERE user_id = v_user_ids[j]
        AND week_key = p_week_key;
    END LOOP;
  END LOOP;

  RETURN v_total;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 2. process_weekly_league_cycle()
-- Her Pazar 23:59 (İstanbul) çalışır.
--
-- Adımlar:
--   1. Mevcut haftayı kapat (sıralama + terfi/düşme)
--   2. Placement kullanıcılarını lige yerleştir
--   3. Yeni hafta membership'lerini oluştur
--   4. Cohort dağıtımı yap
--   5. Sezon sayacını güncelle
--   6. Bildirimleri gönder
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.process_weekly_league_cycle()
RETURNS JSONB AS $$
DECLARE
  v_current_week  TEXT;
  v_next_week     TEXT;
  v_season        RECORD;
  v_cohort        RECORD;
  v_member        RECORD;
  v_league        RECORD;
  v_rank_counter  INT;
  v_total_in_cohort INT;
  v_promoted_count INT := 0;
  v_relegated_count INT := 0;
  v_placed_count   INT := 0;
  v_new_league_id  SMALLINT;
BEGIN
  v_current_week := public.get_current_week_key();

  -- Gelecek haftanın key'i (ISO week)
  v_next_week := to_char(
    (now() AT TIME ZONE 'Europe/Istanbul') + interval '7 days',
    'IYYY-"W"IW'
  );

  -- Aktif sezonu al
  SELECT * INTO v_season FROM public.seasons WHERE is_active = TRUE LIMIT 1;
  IF v_season IS NULL THEN
    RAISE EXCEPTION 'Aktif sezon bulunamadı!';
  END IF;

  -- ═══════════════════════════════════════════
  -- ADIM 1: Mevcut haftayı kapat
  -- Her cohort için sıralama hesapla ve terfi/düşme belirle
  -- ═══════════════════════════════════════════

  FOR v_cohort IN
    SELECT lc.id AS cohort_id, lc.league_id, lc.member_count,
           l.promote_top, l.relegate_bottom
    FROM public.league_cohorts lc
    JOIN public.leagues l ON l.id = lc.league_id
    WHERE lc.week_key = v_current_week AND lc.is_active = TRUE
  LOOP
    -- Cohort üyelerini skorlarına göre sırala
    v_rank_counter := 0;

    SELECT COUNT(*) INTO v_total_in_cohort
    FROM public.league_memberships
    WHERE cohort_id = v_cohort.cohort_id;

    FOR v_member IN
      SELECT lm.id AS membership_id, lm.user_id,
             COALESCE(ws.total_score, 0) AS score
      FROM public.league_memberships lm
      LEFT JOIN public.weekly_scores ws
        ON ws.user_id = lm.user_id AND ws.week_key = v_current_week
      WHERE lm.cohort_id = v_cohort.cohort_id
      ORDER BY COALESCE(ws.total_score, 0) DESC
    LOOP
      v_rank_counter := v_rank_counter + 1;

      UPDATE public.league_memberships SET
        final_rank = v_rank_counter,
        final_score = v_member.score,
        promoted = (v_rank_counter <= v_cohort.promote_top AND v_cohort.promote_top > 0),
        relegated = (v_rank_counter > (v_total_in_cohort - v_cohort.relegate_bottom) AND v_cohort.relegate_bottom > 0)
      WHERE id = v_member.membership_id;
    END LOOP;

    -- Cohort'u kapat
    UPDATE public.league_cohorts SET is_active = FALSE WHERE id = v_cohort.cohort_id;
  END LOOP;

  -- ═══════════════════════════════════════════
  -- ADIM 2: Yeni hafta membership'lerini oluştur
  -- Terfi/düşme sonuçlarına göre yeni lige ata
  -- ═══════════════════════════════════════════

  FOR v_member IN
    SELECT lm.user_id, lm.league_id, lm.promoted, lm.relegated
    FROM public.league_memberships lm
    WHERE lm.week_key = v_current_week
      AND lm.cohort_id IS NOT NULL
  LOOP
    -- Yeni lig hesapla
    v_new_league_id := v_member.league_id;

    IF v_member.promoted AND v_member.league_id < 4 THEN
      v_new_league_id := v_member.league_id + 1;
      v_promoted_count := v_promoted_count + 1;

      -- Terfi bildirimi
      SELECT display_name INTO v_league FROM public.leagues WHERE id = v_new_league_id;
      INSERT INTO public.notifications (user_id, title, message, type, action_route)
      VALUES (
        v_member.user_id,
        '⬆️ Lig Terfisi!',
        v_league.display_name || ' Lig''ine yükseldin! Yeni haftaya güçlü başla.',
        'achievement',
        '/league'
      );

      -- Lig giriş rozetleri
      IF v_new_league_id = 3 THEN
        PERFORM public.award_badge(v_member.user_id, 'elite_entry');
      ELSIF v_new_league_id = 4 THEN
        PERFORM public.award_badge(v_member.user_id, 'apex_entry');
      END IF;
      PERFORM public.award_badge(v_member.user_id, 'promoted');

    ELSIF v_member.relegated AND v_member.league_id > 1 THEN
      v_new_league_id := v_member.league_id - 1;
      v_relegated_count := v_relegated_count + 1;

      -- Düşme bildirimi (motive edici ton)
      SELECT display_name INTO v_league FROM public.leagues WHERE id = v_new_league_id;
      INSERT INTO public.notifications (user_id, title, message, type, action_route)
      VALUES (
        v_member.user_id,
        '💪 Yeni Başlangıç',
        v_league.display_name || '''da yeni bir hafta! Bu sefer geri dönüş zamanı.',
        'system',
        '/league'
      );
    END IF;

    -- Yeni hafta membership'i oluştur
    INSERT INTO public.league_memberships (user_id, league_id, season_id, week_key)
    VALUES (v_member.user_id, v_new_league_id, v_season.id, v_next_week)
    ON CONFLICT (user_id, week_key) DO NOTHING;
  END LOOP;

  -- ═══════════════════════════════════════════
  -- ADIM 3: Placement kullanıcılarını lige yerleştir
  -- 7+ gün gözlem süresini tamamlayanlar
  -- ═══════════════════════════════════════════

  FOR v_member IN
    SELECT p.id AS user_id,
           COALESCE(ws.total_score, 0) AS score
    FROM public.profiles p
    LEFT JOIN public.weekly_scores ws
      ON ws.user_id = p.id AND ws.week_key = v_current_week
    WHERE p.league_status = 'placement'
      AND p.placement_start_date IS NOT NULL
      AND (CURRENT_DATE - p.placement_start_date) >= 7
  LOOP
    -- Puanına göre lig ata
    v_new_league_id := CASE
      WHEN v_member.score >= 500 THEN 4  -- Zirve
      WHEN v_member.score >= 300 THEN 3  -- Elit
      WHEN v_member.score >= 100 THEN 2  -- Katalizör
      ELSE 1                              -- Momentum
    END;

    -- Membership oluştur
    INSERT INTO public.league_memberships (user_id, league_id, season_id, week_key)
    VALUES (v_member.user_id, v_new_league_id, v_season.id, v_next_week)
    ON CONFLICT (user_id, week_key) DO NOTHING;

    -- Profil güncelle
    UPDATE public.profiles SET league_status = 'active'
    WHERE id = v_member.user_id;

    -- Hoş geldin bildirimi
    SELECT display_name INTO v_league FROM public.leagues WHERE id = v_new_league_id;
    INSERT INTO public.notifications (user_id, title, message, type, action_route)
    VALUES (
      v_member.user_id,
      '🎉 Lige Yerleştin!',
      'Gözlem periyodun tamamlandı. ' || v_league.display_name || ' Lig''inde yarışmaya başlıyorsun!',
      'achievement',
      '/league'
    );

    v_placed_count := v_placed_count + 1;
  END LOOP;

  -- ═══════════════════════════════════════════
  -- ADIM 4: Cohort dağıtımı (her lig için)
  -- ═══════════════════════════════════════════

  FOR v_league IN SELECT id FROM public.leagues ORDER BY id LOOP
    PERFORM public.distribute_users_to_cohorts(
      v_league.id, v_next_week, v_season.id
    );
  END LOOP;

  -- ═══════════════════════════════════════════
  -- ADIM 5: Sezon sayacını güncelle
  -- ═══════════════════════════════════════════

  UPDATE public.seasons SET
    weeks_elapsed = weeks_elapsed + 1,
    end_week_key = v_current_week
  WHERE id = v_season.id;

  -- 12 hafta dolmuşsa sezonluk sıfırlamayı tetikle
  IF v_season.weeks_elapsed + 1 >= 12 THEN
    PERFORM public.process_seasonal_reset();
  END IF;

  RAISE LOG '[League Cycle] Hafta % tamamlandı → %. Terfi: %, Düşme: %, Placement: %',
    v_current_week, v_next_week, v_promoted_count, v_relegated_count, v_placed_count;

  RETURN jsonb_build_object(
    'current_week', v_current_week,
    'next_week', v_next_week,
    'promoted', v_promoted_count,
    'relegated', v_relegated_count,
    'placed', v_placed_count
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 3. process_seasonal_reset()
-- Her 12 haftada bir çalışır.
--
-- Adımlar:
--   1. Zirve şampiyonuna "Sezon Şampiyonu" rozeti ver
--   2. Mevcut sezonu kapat
--   3. Yeni sezonu başlat
--   4. Tüm kullanıcıları gözlem periyoduna al
-- ══════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.process_seasonal_reset()
RETURNS VOID AS $$
DECLARE
  v_season        RECORD;
  v_current_week  TEXT;
  v_next_week     TEXT;
  v_new_season_id INT;
  v_champion      RECORD;
BEGIN
  v_current_week := public.get_current_week_key();
  v_next_week := to_char(
    (now() AT TIME ZONE 'Europe/Istanbul') + interval '7 days',
    'IYYY-"W"IW'
  );

  SELECT * INTO v_season FROM public.seasons WHERE is_active = TRUE LIMIT 1;
  IF v_season IS NULL THEN RETURN; END IF;

  -- ═══════════════════════════════════════════
  -- ADIM 1: Zirve şampiyonlarına rozet ver
  -- Son haftadaki Zirve ligi üyelerinin en iyileri
  -- ═══════════════════════════════════════════

  FOR v_champion IN
    SELECT lm.user_id, lm.final_rank, lm.final_score
    FROM public.league_memberships lm
    WHERE lm.league_id = 4  -- Zirve
      AND lm.week_key = v_current_week
      AND lm.final_rank = 1 -- 1. sıra
    ORDER BY lm.final_score DESC
    LIMIT 10  -- Çoklu cohort olabilir — her cohort'un 1.'si
  LOOP
    PERFORM public.award_badge(
      v_champion.user_id,
      'season_champion',
      jsonb_build_object(
        'season_number', v_season.season_number,
        'final_score', v_champion.final_score,
        'final_rank', v_champion.final_rank
      )
    );

    -- Şampiyonluk bildirimi
    INSERT INTO public.notifications (user_id, title, message, type, action_route)
    VALUES (
      v_champion.user_id,
      '🏆 Sezon Şampiyonu!',
      'Sezon ' || v_season.season_number || ' Zirve Lig şampiyonu oldun! Bu nişan profilinde kalıcı olarak görünecek.',
      'achievement',
      '/badges'
    );
  END LOOP;

  -- ═══════════════════════════════════════════
  -- ADIM 2: Mevcut sezonu kapat
  -- ═══════════════════════════════════════════

  UPDATE public.seasons SET
    is_active = FALSE,
    ended_at = now(),
    end_week_key = v_current_week
  WHERE id = v_season.id;

  -- ═══════════════════════════════════════════
  -- ADIM 3: Yeni sezonu başlat
  -- ═══════════════════════════════════════════

  INSERT INTO public.seasons (season_number, start_week_key, is_active, weeks_elapsed)
  VALUES (v_season.season_number + 1, v_next_week, TRUE, 0)
  RETURNING id INTO v_new_season_id;

  -- ═══════════════════════════════════════════
  -- ADIM 4: Tüm aktif kullanıcıları gözlem periyoduna al
  -- ═══════════════════════════════════════════

  UPDATE public.profiles SET
    league_status = 'placement',
    placement_start_date = CURRENT_DATE
  WHERE league_status = 'active';

  -- Sezon sıfırlama bildirimi (tüm aktif kullanıcılara)
  INSERT INTO public.notifications (user_id, title, message, type, action_route)
  SELECT
    p.id,
    '🔄 Yeni Sezon Başladı!',
    'Sezon ' || (v_season.season_number + 1) || ' başladı! Herkes yeniden gözlem periyodundan geçecek. En iyi performansını göster!',
    'system',
    '/league'
  FROM public.profiles p
  WHERE p.league_status = 'placement'
    AND p.onboarding_completed = TRUE;

  RAISE LOG '[Season Reset] Sezon % kapatıldı, Sezon % başlatıldı.',
    v_season.season_number, v_season.season_number + 1;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public;


-- ══════════════════════════════════════════════════════
-- 4. pg_cron SCHEDULE KAYITLARI
--
-- NOT: Supabase pg_cron UTC'de çalışır.
-- İstanbul (UTC+3):
--   23:59 İstanbul = 20:59 UTC
--   00:05 İstanbul = 21:05 UTC
-- ══════════════════════════════════════════════════════

-- Haftalık lig döngüsü: Her Pazar 23:59 İstanbul (20:59 UTC)
SELECT cron.schedule(
  'weekly_league_cycle',
  '59 20 * * 0',  -- Pazar 20:59 UTC = 23:59 İstanbul
  $$SELECT public.process_weekly_league_cycle()$$
);

-- Günlük idle sayacı artırma: Her gün 00:05 İstanbul (21:05 UTC önceki gün)
SELECT cron.schedule(
  'daily_increment_idle',
  '5 21 * * *',   -- Her gün 21:05 UTC = 00:05 İstanbul (ertesi gün)
  $$SELECT public.increment_idle_days()$$
);

-- Günlük puan erimesi: Her gün 00:10 İstanbul (idle artırımından sonra)
SELECT cron.schedule(
  'daily_decay_penalties',
  '10 21 * * *',  -- Her gün 21:10 UTC = 00:10 İstanbul (ertesi gün)
  $$SELECT public.apply_decay_penalties()$$
);


-- ══════════════════════════════════════════════════════
-- 5. Güvenlik: Cron fonksiyon izinleri
-- ══════════════════════════════════════════════════════

REVOKE EXECUTE ON FUNCTION public.distribute_users_to_cohorts FROM public, anon;
GRANT EXECUTE ON FUNCTION public.distribute_users_to_cohorts TO service_role;

REVOKE EXECUTE ON FUNCTION public.process_weekly_league_cycle FROM public, anon;
GRANT EXECUTE ON FUNCTION public.process_weekly_league_cycle TO service_role;

REVOKE EXECUTE ON FUNCTION public.process_seasonal_reset FROM public, anon;
GRANT EXECUTE ON FUNCTION public.process_seasonal_reset TO service_role;
