-- ═══════════════════════════════════════════════════════════════
-- Just One+ — Faz 2: Rival Alert & Performans Trendleri
-- Migration 06: RPC'ler, Tercih Tablosu, Cron Jobs
-- ═══════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────
-- 1. USER NOTIFICATION PREFERENCES TABLOSU
-- ─────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.user_notification_preferences (
  user_id                      UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  push_enabled                 BOOLEAN NOT NULL DEFAULT TRUE,
  in_app_gamification_enabled  BOOLEAN NOT NULL DEFAULT TRUE,
  updated_at                   TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- RLS
ALTER TABLE public.user_notification_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own preferences"
  ON public.user_notification_preferences FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can update own preferences"
  ON public.user_notification_preferences FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can insert own preferences"
  ON public.user_notification_preferences FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- Auto-create preferences on first access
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

-- ─────────────────────────────────────────────────────
-- 2. RIVAL ALERT RPC
-- ─────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.process_rival_alerts()
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE
  -- Eşik sabitleri
  c_promotion_threshold  CONSTANT INT := 20;      -- Terfiye yakınlık
  c_relegation_threshold CONSTANT INT := 15;       -- Düşmeye yakınlık
  c_rival_threshold      CONSTANT INT := 10;       -- Rakip yakınlığı (sabit minimum)
  c_dynamic_pct          CONSTANT NUMERIC := 0.10; -- Cohort ortalamasının %10'u
  c_scan_range           CONSTANT INT := 5;        -- Sınır çevresinde kaç kişi taransın
  c_anti_spam_hours      CONSTANT INT := 72;       -- 3 gün = aynı tip bildirim tekrarlanmaz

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
  v_promo_cutoff   NUMERIC;
  v_releg_cutoff   NUMERIC;
  v_total_sent     INT := 0;
  v_prefs_enabled  BOOLEAN;
  v_title          TEXT;
  v_message        TEXT;
  v_notif_subtype  TEXT;  -- spam kontrolü için alt tip
BEGIN
  -- Güncel hafta key'i
  v_current_week := public.get_current_week_key();

  -- Aktif cohort'ları tara
  FOR v_cohort IN
    SELECT lc.id AS cohort_id, lc.league_id, lc.week_key
    FROM league_cohorts lc
    WHERE lc.week_key = v_current_week
  LOOP
    -- Lig bilgisi
    SELECT * INTO v_league
    FROM leagues
    WHERE id = v_cohort.league_id;

    -- Cohort üyelerini sıralı çek
    -- Sıralama: weekly_scores.total_score DESC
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
      IF v_effective_thresh < 3 THEN
        v_effective_thresh := 3; -- Minimum 3 puan
      END IF;

      v_title := NULL;
      v_message := NULL;
      v_notif_subtype := NULL;

      -- ═══ KONTROL 1: TERFİ YAKINI ═══
      IF v_league.promote_top > 0
        AND v_member.rank > v_league.promote_top
        AND v_member.rank <= (v_league.promote_top + c_scan_range)
      THEN
        -- Terfi çizgisindeki puanı bul
        SELECT COALESCE(ws.total_score, 0) INTO v_promo_cutoff
        FROM league_memberships lm2
        LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
        WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
        ORDER BY COALESCE(ws.total_score, 0) DESC
        LIMIT 1 OFFSET (v_league.promote_top - 1);

        v_diff_to_promo := v_promo_cutoff - v_member.score;

        IF v_diff_to_promo <= c_promotion_threshold AND v_diff_to_promo > 0 THEN
          v_title := '🏆 Terfiye çok yakınsın!';
          v_message := v_league.display_name || ' liginde terfiye sadece '
            || ROUND(v_diff_to_promo)::TEXT || ' puan kaldı! Bir antrenman işi çözer.';
          v_notif_subtype := 'rival_promotion';
        END IF;
      END IF;

      -- ═══ KONTROL 2: DÜŞME TEHDİDİ ═══
      IF v_title IS NULL
        AND v_league.relegate_bottom > 0
        AND v_member.rank > (v_member.total_count - v_league.relegate_bottom - c_scan_range)
        AND v_member.rank <= v_member.total_count
      THEN
        -- Düşme çizgisindeki puanı bul
        SELECT COALESCE(ws.total_score, 0) INTO v_releg_cutoff
        FROM league_memberships lm2
        LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
        WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
        ORDER BY COALESCE(ws.total_score, 0) DESC
        LIMIT 1 OFFSET (v_member.total_count - v_league.relegate_bottom - 1);

        v_diff_to_releg := v_member.score - v_releg_cutoff;

        IF v_diff_to_releg <= c_relegation_threshold THEN
          IF v_member.rank > (v_member.total_count - v_league.relegate_bottom) THEN
            -- Zaten düşme bölgesinde
            v_title := '⚠️ Dikkat, düşme bölgesindesin!';
            v_message := 'Güvenli bölgeye ' || ROUND(ABS(v_diff_to_releg))::TEXT
              || ' puan uzaktasın. Bu hafta sonu harekete geç!';
          ELSE
            -- Düşme sınırına yakın
            v_title := '⚠️ Düşme tehlikesi yaklaşıyor!';
            v_message := 'Düşme bölgesine sadece ' || ROUND(v_diff_to_releg)::TEXT
              || ' puan uzaktasın. Dikkatli ol!';
          END IF;
          v_notif_subtype := 'rival_relegation';
        END IF;
      END IF;

      -- ═══ KONTROL 3: RAKİP YAKINI ═══
      IF v_title IS NULL THEN
        -- Bir üst sıradaki rakiple fark
        IF v_member.rank > 1 THEN
          SELECT COALESCE(ws.total_score, 0) INTO v_score_above
          FROM league_memberships lm2
          LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
          WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
          ORDER BY COALESCE(ws.total_score, 0) DESC
          LIMIT 1 OFFSET (v_member.rank - 2);

          IF (v_score_above - v_member.score) <= v_effective_thresh
            AND (v_score_above - v_member.score) > 0
          THEN
            v_title := '🔥 Rakibini yakalayabilirsin!';
            v_message := 'Bir üst sırandaki rakibinle aranda sadece '
              || ROUND(v_score_above - v_member.score)::TEXT || ' puan var!';
            v_notif_subtype := 'rival_chase';
          END IF;
        END IF;

        -- Bir alt sıradaki rakiple fark
        IF v_title IS NULL AND v_member.rank < v_member.total_count THEN
          SELECT COALESCE(ws.total_score, 0) INTO v_score_below
          FROM league_memberships lm2
          LEFT JOIN weekly_scores ws ON ws.user_id = lm2.user_id AND ws.week_key = v_current_week
          WHERE lm2.cohort_id = v_cohort.cohort_id::TEXT
          ORDER BY COALESCE(ws.total_score, 0) DESC
          LIMIT 1 OFFSET v_member.rank;

          IF (v_member.score - v_score_below) <= v_effective_thresh
            AND (v_member.score - v_score_below) >= 0
          THEN
            v_title := '👀 Dikkat, yakınlar!';
            v_message := 'Altındaki rakibin seni yakalamak üzere, aranda sadece '
              || ROUND(v_member.score - v_score_below)::TEXT || ' puan kaldı!';
            v_notif_subtype := 'rival_threat';
          END IF;
        END IF;
      END IF;

      -- ═══ BİLDİRİM GÖNDER ═══
      IF v_title IS NOT NULL THEN
        -- Anti-spam kontrolü: Son 72 saat içinde aynı alt tipte bildirim var mı?
        IF NOT EXISTS (
          SELECT 1 FROM notifications
          WHERE user_id = v_member.user_id
            AND type = 'achievement'
            AND action_route = '/ranking'
            AND message LIKE '%' || v_notif_subtype || '%'
            AND created_at >= (now() - (c_anti_spam_hours || ' hours')::INTERVAL)
            AND deleted_at IS NULL
        ) THEN
          INSERT INTO notifications (user_id, title, message, type, action_route)
          VALUES (
            v_member.user_id,
            v_title,
            v_message || ' #' || v_notif_subtype,
            'achievement',
            '/ranking'
          );
          v_total_sent := v_total_sent + 1;
        END IF;
      END IF;

    END LOOP; -- member loop
  END LOOP; -- cohort loop

  RAISE NOTICE '[RivalAlerts] % bildirim gönderildi (hafta: %)', v_total_sent, v_current_week;

  RETURN jsonb_build_object(
    'week_key', v_current_week,
    'notifications_sent', v_total_sent
  );
END;
$$;

-- Güvenlik: Sadece service_role çalıştırabilir
REVOKE ALL ON FUNCTION public.process_rival_alerts() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.process_rival_alerts() TO service_role;

-- ─────────────────────────────────────────────────────
-- 3. PERFORMANS GEÇMİŞİ RPC
-- ─────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_performance_history(
  p_season_id INT DEFAULT NULL
)
RETURNS TABLE (
  week_key         TEXT,
  total_score      NUMERIC(10,2),
  breakdown        JSONB,
  league_name      TEXT,
  league_tier      INT,
  final_rank       INT,
  cohort_total     BIGINT,
  was_promoted     BOOLEAN,
  was_relegated    BOOLEAN,
  season_number    INT
)
LANGUAGE plpgsql STABLE SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    ws.week_key,
    ws.total_score,
    ws.breakdown,
    l.display_name AS league_name,
    l.tier AS league_tier,
    lm.final_rank,
    (SELECT COUNT(*)::BIGINT FROM league_memberships lm3 WHERE lm3.cohort_id = lm.cohort_id) AS cohort_total,
    COALESCE(lm.promoted, FALSE) AS was_promoted,
    COALESCE(lm.relegated, FALSE) AS was_relegated,
    s.season_number
  FROM weekly_scores ws
  LEFT JOIN league_memberships lm
    ON lm.user_id = ws.user_id AND lm.week_key = ws.week_key
  LEFT JOIN league_cohorts lc
    ON lc.id = lm.cohort_id::UUID
  LEFT JOIN leagues l
    ON l.id = COALESCE(lm.league_id, lc.league_id)
  LEFT JOIN seasons s
    ON ws.week_key >= s.start_week_key AND ws.week_key <= s.end_week_key
  WHERE ws.user_id = auth.uid()
    AND (p_season_id IS NULL OR s.id = p_season_id)
  ORDER BY ws.week_key ASC;
END;
$$;

-- ─────────────────────────────────────────────────────
-- 4. SEZON ŞAMPİYONU ROZETLERİ RPC
-- ─────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_season_champion_badges(
  p_user_id UUID DEFAULT auth.uid()
)
RETURNS TABLE (
  season_number  INT,
  badge_name     TEXT,
  earned_at      TIMESTAMPTZ
)
LANGUAGE plpgsql STABLE SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    s.season_number,
    b.display_name AS badge_name,
    ub.earned_at
  FROM user_badges ub
  JOIN badges b ON b.id = ub.badge_id
  LEFT JOIN seasons s ON s.id = ub.season_id
  WHERE ub.user_id = p_user_id
    AND b.category = 'season'
    AND b.slug = 'sezon_sampiyonu'
  ORDER BY ub.earned_at DESC;
END;
$$;

-- ─────────────────────────────────────────────────────
-- 5. CRON SCHEDULE — Rival Alerts
-- ─────────────────────────────────────────────────────

-- Çarşamba 23:00 İstanbul = 20:00 UTC
SELECT cron.schedule(
  'rival-alerts-wednesday',
  '0 20 * * 3',
  $$SELECT public.process_rival_alerts()$$
);

-- Cumartesi 23:00 İstanbul = 20:00 UTC
SELECT cron.schedule(
  'rival-alerts-saturday',
  '0 20 * * 6',
  $$SELECT public.process_rival_alerts()$$
);

-- ─────────────────────────────────────────────────────
-- 6. YETKI AYARLARI
-- ─────────────────────────────────────────────────────

GRANT EXECUTE ON FUNCTION public.get_or_create_notification_preferences() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_performance_history(INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_season_champion_badges(UUID) TO authenticated;
