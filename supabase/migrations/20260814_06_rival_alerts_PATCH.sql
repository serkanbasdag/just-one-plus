-- ═══════════════════════════════════════════════════════════════
-- Just One+ — Faz 2 YAMA (Patch)
-- Önceki migration'ı zaten çalıştırdıysan bunu kullan.
-- Sadece değişen kısımları uygular.
-- ═══════════════════════════════════════════════════════════════

-- 1. Kolon isimlerini değiştir (minimalist yapı)
DO $$
BEGIN
  -- Eski kolonlar varsa yeniden adlandır
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'user_notification_preferences'
    AND column_name = 'rival_alerts_enabled'
  ) THEN
    ALTER TABLE public.user_notification_preferences
      RENAME COLUMN rival_alerts_enabled TO in_app_gamification_enabled;
  END IF;

  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'user_notification_preferences'
    AND column_name = 'rival_alerts_push'
  ) THEN
    ALTER TABLE public.user_notification_preferences
      RENAME COLUMN rival_alerts_push TO push_enabled;
  END IF;
END $$;

-- 2. get_or_create RPC'yi güncelle (yeni kolon adlarıyla)
CREATE OR REPLACE FUNCTION public.get_or_create_notification_preferences()
RETURNS public.user_notification_preferences
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  v_prefs public.user_notification_preferences;
BEGIN
  SELECT * INTO v_prefs
  FROM public.user_notification_preferences
  WHERE user_id = auth.uid();

  IF NOT FOUND THEN
    INSERT INTO public.user_notification_preferences (user_id)
    VALUES (auth.uid())
    RETURNING * INTO v_prefs;
  END IF;

  RETURN v_prefs;
END;
$$;

-- 3. process_rival_alerts RPC'yi düzelt (RECORD[] kaldırıldı + yeni kolon adı)
CREATE OR REPLACE FUNCTION public.process_rival_alerts()
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  -- Eşik sabitleri
  c_promotion_threshold  CONSTANT INT := 20;
  c_relegation_threshold CONSTANT INT := 15;
  c_rival_threshold      CONSTANT INT := 10;
  c_dynamic_pct          CONSTANT NUMERIC := 0.10;
  c_scan_range           CONSTANT INT := 5;
  c_anti_spam_hours      CONSTANT INT := 72;

  v_current_week   TEXT;
  v_cohort         RECORD;
  v_member         RECORD;
  v_league         RECORD;
  v_cohort_avg     NUMERIC;
  v_dynamic_thresh NUMERIC;
  v_effective_thresh NUMERIC;
  v_score_above    NUMERIC;
  v_score_below    NUMERIC;
  v_diff_to_promo  NUMERIC;
  v_diff_to_releg  NUMERIC;
  v_prefs_enabled  BOOLEAN;
  v_alert_type     TEXT;
  v_alert_body     TEXT;
  v_total_alerts   INT := 0;
  v_promo_boundary INT;
  v_releg_boundary INT;
BEGIN
  -- Güncel hafta anahtarı
  v_current_week := to_char(CURRENT_DATE, 'IYYY') || '-W' || to_char(CURRENT_DATE, 'IW');

  -- Her aktif kohort için
  FOR v_cohort IN
    SELECT DISTINCT cohort_id
    FROM league_memberships
    WHERE week_key = v_current_week
      AND status = 'active'
  LOOP
    -- Kohortun lig bilgisini al
    SELECT l.* INTO v_league
    FROM leagues l
    JOIN league_memberships lm ON lm.league_id = l.id
    WHERE lm.cohort_id = v_cohort.cohort_id::TEXT
      AND lm.week_key = v_current_week
    LIMIT 1;

    IF v_league IS NULL THEN
      CONTINUE;
    END IF;

    v_promo_boundary := v_league.promote_top;
    v_releg_boundary := v_league.relegate_bottom;

    -- Kohort üyeleri
    FOR v_member IN
      SELECT
        lm.user_id,
        COALESCE(ws.total_score, 0) AS score,
        ROW_NUMBER() OVER (ORDER BY COALESCE(ws.total_score, 0) DESC) AS rank,
        COUNT(*) OVER () AS total_count,
        AVG(COALESCE(ws.total_score, 0)) OVER () AS avg_score,
        p.full_name
      FROM league_memberships lm
      LEFT JOIN weekly_scores ws ON ws.user_id = lm.user_id AND ws.week_key = v_current_week
      LEFT JOIN profiles p ON p.user_id = lm.user_id
      WHERE lm.cohort_id = v_cohort.cohort_id::TEXT
    LOOP
      -- Kullanıcının bildirim tercihi (oyunlaştırma in-app)
      SELECT in_app_gamification_enabled INTO v_prefs_enabled
      FROM user_notification_preferences
      WHERE user_id = v_member.user_id;

      -- Tercih yoksa varsayılan TRUE
      IF v_prefs_enabled IS NULL THEN
        v_prefs_enabled := TRUE;
      END IF;

      -- Bildirimler kapalıysa atla
      IF NOT v_prefs_enabled THEN
        CONTINUE;
      END IF;

      -- Dinamik eşik hesapla
      v_cohort_avg := COALESCE(v_member.avg_score, 0);
      v_dynamic_thresh := v_cohort_avg * c_dynamic_pct;
      v_effective_thresh := LEAST(c_rival_threshold, v_dynamic_thresh);
      IF v_effective_thresh < 3 THEN v_effective_thresh := 3; END IF;

      v_alert_type := NULL;
      v_alert_body := NULL;

      -- ═══ KONTROL 1: Terfiye yakınlık ═══
      IF v_promo_boundary > 0 AND v_member.rank > v_promo_boundary
         AND v_member.rank <= (v_promo_boundary + c_scan_range) THEN

        SELECT COALESCE(ws.total_score, 0) INTO v_score_above
        FROM league_memberships lm2
        LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
        WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
          AND lm2.user_id != v_member.user_id
        ORDER BY COALESCE(ws.total_score, 0) DESC
        OFFSET (v_promo_boundary - 1)
        LIMIT 1;

        v_diff_to_promo := COALESCE(v_score_above, 0) - v_member.score;

        IF v_diff_to_promo >= 0 AND v_diff_to_promo <= c_promotion_threshold THEN
          v_alert_type := 'promotion_opportunity';
          v_alert_body := 'Terfi çizgisine sadece ' || v_diff_to_promo::INT || ' puan uzaktasın! 🔥';
        END IF;
      END IF;

      -- ═══ KONTROL 2: Düşme tehlikesi ═══
      IF v_alert_type IS NULL
         AND v_releg_boundary > 0
         AND v_member.rank > (v_member.total_count - v_releg_boundary) THEN

        v_diff_to_releg := 0;
        IF v_member.total_count - v_releg_boundary > 0 THEN
          SELECT COALESCE(ws.total_score, 0) INTO v_score_above
          FROM league_memberships lm2
          LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
          WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
            AND lm2.user_id != v_member.user_id
          ORDER BY COALESCE(ws.total_score, 0) DESC
          OFFSET (v_member.total_count - v_releg_boundary - 1)
          LIMIT 1;

          v_diff_to_releg := v_member.score - COALESCE(v_score_above, 0);
        END IF;

        IF v_diff_to_releg <= c_relegation_threshold THEN
          v_alert_type := 'relegation_risk';
          v_alert_body := 'Düşme bölgesine sadece ' || GREATEST(v_diff_to_releg, 0)::INT || ' puan kaldı! ⚠️';
        END IF;
      END IF;

      -- ═══ KONTROL 3: Rakip yakınlığı ═══
      IF v_alert_type IS NULL THEN
        SELECT COALESCE(ws.total_score, 0) INTO v_score_above
        FROM league_memberships lm2
        LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
        WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
          AND lm2.user_id != v_member.user_id
        ORDER BY COALESCE(ws.total_score, 0) DESC
        OFFSET (v_member.rank - 2)
        LIMIT 1;

        IF v_score_above IS NOT NULL THEN
          IF (v_score_above - v_member.score) <= v_effective_thresh
             AND (v_score_above - v_member.score) > 0 THEN
            v_alert_type := 'rival_close';
            v_alert_body := 'Üstündeki rakibinle aranızda sadece '
                            || (v_score_above - v_member.score)::INT || ' puan var! 💪';
          END IF;
        END IF;
      END IF;

      -- ═══ BİLDİRİM OLUŞTUR (anti-spam kontrollü) ═══
      IF v_alert_type IS NOT NULL THEN
        -- 72 saatlik anti-spam
        IF NOT EXISTS (
          SELECT 1 FROM notifications
          WHERE user_id = v_member.user_id
            AND type = v_alert_type
            AND created_at > NOW() - INTERVAL '1 hour' * c_anti_spam_hours
        ) THEN
          INSERT INTO notifications (user_id, type, title, body)
          VALUES (
            v_member.user_id,
            v_alert_type,
            'Lig Durumu',
            v_alert_body
          );
          v_total_alerts := v_total_alerts + 1;
        END IF;
      END IF;

    END LOOP; -- member loop
  END LOOP; -- cohort loop

  RETURN jsonb_build_object(
    'week_key', v_current_week,
    'total_alerts_sent', v_total_alerts,
    'processed_at', now()
  );
END;
$$;

-- 4. get_performance_history
DROP FUNCTION IF EXISTS public.get_performance_history(INT);
CREATE OR REPLACE FUNCTION public.get_performance_history(
  p_season_id INT DEFAULT NULL
)
RETURNS TABLE (
  week_key       TEXT,
  total_score    NUMERIC,
  breakdown      JSONB,
  league_name    TEXT,
  league_tier    INT,
  final_rank     INT,
  cohort_total   INT,
  was_promoted   BOOLEAN,
  was_relegated  BOOLEAN,
  season_number  INT
)
LANGUAGE plpgsql SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    ws.week_key,
    COALESCE(ws.total_score, 0) AS total_score,
    COALESCE(ws.breakdown, '{}'::JSONB) AS breakdown,
    l.name AS league_name,
    l.tier AS league_tier,
    lm.final_rank,
    lm.cohort_total,
    COALESCE(lm.was_promoted, FALSE) AS was_promoted,
    COALESCE(lm.was_relegated, FALSE) AS was_relegated,
    s.season_number
  FROM weekly_scores ws
  LEFT JOIN league_memberships lm ON lm.user_id = ws.user_id AND lm.week_key = ws.week_key
  LEFT JOIN leagues l ON l.id = lm.league_id
  LEFT JOIN seasons s ON ws.week_key >= s.start_week AND ws.week_key <= s.end_week
  WHERE ws.user_id = auth.uid()
    AND (p_season_id IS NULL OR s.id = p_season_id)
  ORDER BY ws.week_key ASC;
END;
$$;

-- 5. get_season_champion_badges
DROP FUNCTION IF EXISTS public.get_season_champion_badges();
CREATE OR REPLACE FUNCTION public.get_season_champion_badges()
RETURNS TABLE (
  season_number INT,
  badge_name    TEXT,
  earned_at     TIMESTAMPTZ
)
LANGUAGE plpgsql SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    s.season_number,
    b.name AS badge_name,
    ub.earned_at
  FROM user_badges ub
  JOIN badges b ON b.id = ub.badge_id
  JOIN seasons s ON b.condition_value::INT = s.id
  WHERE ub.user_id = auth.uid()
    AND b.category = 'season'
  ORDER BY s.season_number ASC;
END;
$$;
