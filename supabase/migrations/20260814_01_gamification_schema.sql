-- ─────────────────────────────────────────────────────
-- Just One+ — Premium Lig & Oyunlaştırma Ekosistemi
-- Migration 1/5: Tablo Şemaları, Indexler, RLS
--
-- Yeni tablolar:
--   • exercise_effort_config  — Egzersiz efor katsayıları (JOIN)
--   • leagues                 — Lig tanımları (statik)
--   • seasons                 — Sezon takibi (12 haftalık)
--   • league_cohorts          — 100 kişilik odalar
--   • league_memberships      — Kullanıcı-cohort ilişkisi
--   • effort_logs             — Normalize edilmiş efor kayıtları
--   • weekly_scores           — Haftalık materialized skorlar
--   • badges                  — Rozet tanımları
--   • user_badges             — Kullanıcı rozet kazanımları
--   • user_quotas             — Anti-cheat kota takibi
--
-- Mevcut tablo değişiklikleri:
--   • profiles: league_status, placement_week_key
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- 1. exercise_effort_config — Egzersiz Efor Katsayıları
--
-- Core exercises tablosunu kirletmeden JOIN stratejisi.
-- Öncelik: exercise_id > equipment > exercise_type > default
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.exercise_effort_config (
  id                  SERIAL PRIMARY KEY,
  match_type          TEXT NOT NULL CHECK (match_type IN ('exercise', 'category', 'equipment', 'default')),
  match_value         TEXT,                                     -- exercise_id, kategori adı, ekipman key, veya NULL (default)
  base_virtual_weight NUMERIC(5,1) NOT NULL DEFAULT 0,          -- Sanal ağırlık (kg)
  effort_multiplier   NUMERIC(3,2) NOT NULL DEFAULT 1.00,       -- Efor çarpanı
  description         TEXT,                                     -- Açıklama (admin panel için)
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- match_type + match_value benzersiz olmalı
  CONSTRAINT uq_effort_config UNIQUE (match_type, match_value)
);

COMMENT ON TABLE public.exercise_effort_config IS
  'Egzersiz efor katsayıları — core exercises tablosuna dokunmadan JOIN ile kullanılır.';

-- ══════════════════════════════════════════════════════
-- 2. leagues — Lig Tanımları (Statik Lookup)
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.leagues (
  id               SMALLINT PRIMARY KEY,
  name             TEXT NOT NULL UNIQUE,         -- 'momentum', 'katalizor', 'elit', 'zirve'
  display_name     TEXT NOT NULL,                -- 'Momentum', 'Katalizör', 'Elit', 'Zirve'
  tier             SMALLINT NOT NULL UNIQUE,     -- 1 (en düşük) → 4 (en yüksek)
  color_hex        TEXT NOT NULL,
  icon_name        TEXT NOT NULL,                -- Flutter material icon adı
  promote_top      SMALLINT NOT NULL DEFAULT 10, -- Terfi eden üst sıra sayısı
  relegate_bottom  SMALLINT NOT NULL DEFAULT 10, -- Düşen alt sıra sayısı
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.leagues IS
  'Statik lig tanımları — 4 lig: Momentum, Katalizör, Elit, Zirve.';

-- Seed data
INSERT INTO public.leagues (id, name, display_name, tier, color_hex, icon_name, promote_top, relegate_bottom)
VALUES
  (1, 'momentum',  'Momentum',  1, '#A0A0A0', 'trending_up',   10, 0),
  (2, 'katalizor', 'Katalizör', 2, '#50C878', 'bolt',          10, 10),
  (3, 'elit',      'Elit',      3, '#4169E1', 'diamond',       10, 10),
  (4, 'zirve',     'Zirve',     4, '#FFD700', 'emoji_events',  0,  10)
ON CONFLICT (id) DO NOTHING;


-- ══════════════════════════════════════════════════════
-- 3. seasons — Sezon Takibi (12 Haftalık Döngü)
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.seasons (
  id              SERIAL PRIMARY KEY,
  season_number   SMALLINT NOT NULL,
  start_week_key  TEXT NOT NULL,               -- '2026-W33'
  end_week_key    TEXT,                        -- '2026-W44' (sezon bitince set edilir)
  started_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  ended_at        TIMESTAMPTZ,
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  weeks_elapsed   SMALLINT NOT NULL DEFAULT 0, -- Geçen hafta sayısı (cron günceller)

  CONSTRAINT uq_season_number UNIQUE (season_number),
  CONSTRAINT uq_active_season EXCLUDE USING btree (is_active WITH =) WHERE (is_active = TRUE)
);

CREATE INDEX IF NOT EXISTS idx_seasons_active ON public.seasons(is_active) WHERE is_active = TRUE;

COMMENT ON TABLE public.seasons IS
  'Sezon takibi — her 12 haftada sıfırlama. Zirve şampiyonlarına kalıcı nişan.';

-- İlk sezonu başlat
INSERT INTO public.seasons (season_number, start_week_key, is_active, weeks_elapsed)
VALUES (1, to_char(now(), 'IYYY-"W"IW'), TRUE, 0)
ON CONFLICT (season_number) DO NOTHING;


-- ══════════════════════════════════════════════════════
-- 4. league_cohorts — 100 Kişilik Odalar
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.league_cohorts (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  league_id       SMALLINT NOT NULL REFERENCES public.leagues(id),
  week_key        TEXT NOT NULL,                    -- '2026-W33'
  season_id       INT REFERENCES public.seasons(id),
  cohort_index    SMALLINT NOT NULL,                -- Aynı lig+haftadaki oda numarası
  member_count    SMALLINT NOT NULL DEFAULT 0,
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT uq_cohort UNIQUE (league_id, week_key, cohort_index)
);

CREATE INDEX IF NOT EXISTS idx_cohorts_week ON public.league_cohorts(week_key, league_id);
CREATE INDEX IF NOT EXISTS idx_cohorts_active ON public.league_cohorts(is_active) WHERE is_active = TRUE;

COMMENT ON TABLE public.league_cohorts IS
  '100 kişilik yarış odaları. Her hafta ve her lig seviyesi için ayrı cohort''lar oluşturulur.';


-- ══════════════════════════════════════════════════════
-- 5. league_memberships — Kullanıcı-Cohort İlişkisi
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.league_memberships (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  cohort_id       UUID REFERENCES public.league_cohorts(id),
  league_id       SMALLINT NOT NULL REFERENCES public.leagues(id),
  season_id       INT REFERENCES public.seasons(id),
  week_key        TEXT NOT NULL,
  joined_at       TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Hafta sonu sonuçları (cron tarafından güncellenir)
  final_rank      SMALLINT,
  final_score     NUMERIC(10,2),
  promoted        BOOLEAN DEFAULT FALSE,
  relegated       BOOLEAN DEFAULT FALSE,

  CONSTRAINT uq_membership_week UNIQUE (user_id, week_key)
);

CREATE INDEX IF NOT EXISTS idx_membership_user ON public.league_memberships(user_id, week_key DESC);
CREATE INDEX IF NOT EXISTS idx_membership_cohort ON public.league_memberships(cohort_id);
CREATE INDEX IF NOT EXISTS idx_membership_league_week ON public.league_memberships(league_id, week_key);

COMMENT ON TABLE public.league_memberships IS
  'Kullanıcının hafta bazlı lig ve cohort ataması. Terfi/düşme sonuçları da burada tutulur.';


-- ══════════════════════════════════════════════════════
-- 6. effort_logs — Normalize Edilmiş Efor Kayıtları
--
-- Apple Health geçişine hazır: effort_source ile
-- formül bazlı ve cihaz bazlı efor ayrımı yapılır.
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.effort_logs (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  source_type     TEXT NOT NULL CHECK (source_type IN (
                    'workout', 'timer', 'water', 'measurement', 'streak', 'apple_health'
                  )),
  source_id       UUID,                                         -- İlgili kaydın ID'si
  effort_source   TEXT NOT NULL DEFAULT 'formula'
                    CHECK (effort_source IN ('formula', 'apple_health', 'manual')),
  effort_value    NUMERIC(10,2) NOT NULL DEFAULT 0,             -- Normalize edilmiş efor puanı
  raw_data        JSONB,                                        -- Ham veri (debug/audit)
  week_key        TEXT NOT NULL,                                -- '2026-W33'
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- Bir kaynak için tek efor logu (duplicate koruması)
  CONSTRAINT uq_effort_source UNIQUE (user_id, source_type, source_id)
);

CREATE INDEX IF NOT EXISTS idx_effort_user_week ON public.effort_logs(user_id, week_key);
CREATE INDEX IF NOT EXISTS idx_effort_week_key ON public.effort_logs(week_key);
CREATE INDEX IF NOT EXISTS idx_effort_user_created ON public.effort_logs(user_id, created_at DESC);

COMMENT ON TABLE public.effort_logs IS
  'Normalize edilmiş efor kayıtları. Apple Health geçişine hazır effort_source ayrımı.';


-- ══════════════════════════════════════════════════════
-- 7. weekly_scores — Haftalık Materialized Skorlar
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.weekly_scores (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  week_key        TEXT NOT NULL,                                -- '2026-W33'
  total_score     NUMERIC(10,2) NOT NULL DEFAULT 0,
  breakdown       JSONB NOT NULL DEFAULT '{
    "workout": 0, "timer": 0, "water": 0,
    "measurement": 0, "streak": 0, "decay": 0
  }'::JSONB,
  decay_applied   NUMERIC(10,2) NOT NULL DEFAULT 0,             -- Toplam erime cezası
  last_activity   TIMESTAMPTZ,                                  -- Son efor logu zamanı (decay hesabı için)
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),

  CONSTRAINT uq_weekly_score UNIQUE (user_id, week_key)
);

CREATE INDEX IF NOT EXISTS idx_weekly_scores_week ON public.weekly_scores(week_key, total_score DESC);
CREATE INDEX IF NOT EXISTS idx_weekly_scores_user ON public.weekly_scores(user_id, week_key DESC);

COMMENT ON TABLE public.weekly_scores IS
  'Haftalık materialized skor tablosu. Liderlik sıralaması bu tablodan O(1) okunur.';


-- ══════════════════════════════════════════════════════
-- 8. badges — Rozet Tanımları
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.badges (
  id              TEXT PRIMARY KEY,                             -- 'early_bird', 'streak_7' vb.
  display_name    TEXT NOT NULL,
  description     TEXT NOT NULL,
  icon_name       TEXT NOT NULL,                                -- Flutter Icons veya asset path
  category        TEXT NOT NULL CHECK (category IN (
                    'time', 'streak', 'milestone', 'league', 'social', 'special', 'season'
                  )),
  rarity          TEXT NOT NULL DEFAULT 'common' CHECK (rarity IN (
                    'common', 'rare', 'epic', 'legendary'
                  )),
  condition_type  TEXT NOT NULL,                                -- Engine tarafından yorumlanır
  condition_value JSONB NOT NULL DEFAULT '{}'::JSONB,           -- Koşul parametreleri
  points_reward   INT NOT NULL DEFAULT 0,                       -- Rozet kazanınca bonus puan
  sort_order      INT NOT NULL DEFAULT 0,
  is_repeatable   BOOLEAN NOT NULL DEFAULT FALSE,               -- Sezon rozetleri tekrarlanabilir
  is_active       BOOLEAN NOT NULL DEFAULT TRUE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.badges IS
  'Rozet tanımları — 25+ rozet. Condition_type badge engine tarafından yorumlanır.';


-- ══════════════════════════════════════════════════════
-- 9. user_badges — Kullanıcı Rozet Kazanımları
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.user_badges (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  badge_id        TEXT NOT NULL REFERENCES public.badges(id),
  earned_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  week_key        TEXT,                                         -- Hangi haftada kazanıldı
  season_id       INT REFERENCES public.seasons(id),            -- Hangi sezonda (sezon rozetleri için)
  metadata        JSONB,                                        -- Ek bilgi (örn: {"streak_count": 30, "season_number": 1})

  -- Non-repeatable rozetler için uniqueness
  -- Repeatable rozetler (sezon şampiyonu) season_id ile ayrılır
  CONSTRAINT uq_user_badge UNIQUE (user_id, badge_id, season_id)
);

CREATE INDEX IF NOT EXISTS idx_user_badges_user ON public.user_badges(user_id);
CREATE INDEX IF NOT EXISTS idx_user_badges_badge ON public.user_badges(badge_id);
CREATE INDEX IF NOT EXISTS idx_user_badges_earned ON public.user_badges(user_id, earned_at DESC);

COMMENT ON TABLE public.user_badges IS
  'Kullanıcı rozet kazanımları. Sezon rozetleri season_id ile tekrarlanabilir.';


-- ══════════════════════════════════════════════════════
-- 10. user_quotas — Anti-Cheat Kota Takibi
-- ══════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS public.user_quotas (
  user_id                 UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,

  -- Su puanı kotası
  last_water_reward_date  DATE,                                 -- Son su puanı alınan gün

  -- Ölçüm puanı kotası
  last_measurement_reward_date DATE,                            -- Son ölçüm puanı alınan gün

  -- Antrenman cooldown
  last_workout_at         TIMESTAMPTZ,                          -- Son antrenman bitiş zamanı
  workouts_today_count    SMALLINT NOT NULL DEFAULT 0,          -- Bugünkü antrenman sayısı
  workouts_today_date     DATE,                                 -- Sayacın ait olduğu gün

  -- Decay takibi
  last_effort_at          TIMESTAMPTZ,                          -- Son efor logu zamanı
  consecutive_idle_days   SMALLINT NOT NULL DEFAULT 0,          -- Üst üste boş gün sayısı

  updated_at              TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.user_quotas IS
  'Anti-cheat kota takibi — su, ölçüm, antrenman limitleri ve decay takibi.';


-- ══════════════════════════════════════════════════════
-- 11. profiles — Lig Durumu Sütunları
-- ══════════════════════════════════════════════════════

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS league_status TEXT NOT NULL DEFAULT 'placement'
    CHECK (league_status IN ('placement', 'active', 'inactive'));

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS placement_start_date DATE;

COMMENT ON COLUMN public.profiles.league_status IS
  'Lig durumu: placement (gözlem), active (ligde), inactive (pasif).';
COMMENT ON COLUMN public.profiles.placement_start_date IS
  'Gözlem periyodu başlangıç tarihi. 7 gün sonra lige yerleştirilir.';


-- ══════════════════════════════════════════════════════
-- 12. RLS POLİTİKALARI — Tüm Yeni Tablolar
-- ══════════════════════════════════════════════════════

-- ── exercise_effort_config (herkes okuyabilir, sadece admin yazabilir) ──
ALTER TABLE public.exercise_effort_config ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read effort config"
  ON public.exercise_effort_config FOR SELECT
  USING (TRUE);

-- ── leagues (herkes okuyabilir) ──
ALTER TABLE public.leagues ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read leagues"
  ON public.leagues FOR SELECT
  USING (TRUE);

-- ── seasons (herkes okuyabilir) ──
ALTER TABLE public.seasons ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read seasons"
  ON public.seasons FOR SELECT
  USING (TRUE);

-- ── league_cohorts (authenticated okuyabilir) ──
ALTER TABLE public.league_cohorts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated can read cohorts"
  ON public.league_cohorts FOR SELECT
  USING (auth.role() = 'authenticated');

-- ── league_memberships (kendi kaydını ve cohort arkadaşlarını görebilir) ──
ALTER TABLE public.league_memberships ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own memberships"
  ON public.league_memberships FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can view cohort memberships"
  ON public.league_memberships FOR SELECT
  USING (
    cohort_id IN (
      SELECT lm.cohort_id FROM public.league_memberships lm
      WHERE lm.user_id = auth.uid()
    )
  );

-- ── effort_logs (sadece kendi kayıtları) ──
ALTER TABLE public.effort_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own effort logs"
  ON public.effort_logs FOR SELECT
  USING (auth.uid() = user_id);

-- ── weekly_scores (cohort arkadaşları görebilir — leaderboard için) ──
ALTER TABLE public.weekly_scores ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own weekly scores"
  ON public.weekly_scores FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Authenticated can read all weekly scores"
  ON public.weekly_scores FOR SELECT
  USING (auth.role() = 'authenticated');

-- ── badges (herkes okuyabilir) ──
ALTER TABLE public.badges ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read badges"
  ON public.badges FOR SELECT
  USING (TRUE);

-- ── user_badges (kendi rozetleri + başkalarının rozetleri görünür) ──
ALTER TABLE public.user_badges ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated can read all user badges"
  ON public.user_badges FOR SELECT
  USING (auth.role() = 'authenticated');

-- ── user_quotas (sadece kendi kaydı — aslında client okumaz, trigger kullanır) ──
ALTER TABLE public.user_quotas ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own quotas"
  ON public.user_quotas FOR SELECT
  USING (auth.uid() = user_id);


-- ══════════════════════════════════════════════════════
-- 13. updated_at Trigger'ları (Yeni tablolar için)
-- ══════════════════════════════════════════════════════

-- update_updated_at_column() zaten mevcut (profiles migration'dan)

CREATE TRIGGER update_effort_config_updated_at
  BEFORE UPDATE ON public.exercise_effort_config
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_weekly_scores_updated_at
  BEFORE UPDATE ON public.weekly_scores
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_user_quotas_updated_at
  BEFORE UPDATE ON public.user_quotas
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
