-- ─────────────────────────────────────────────────────
-- Just One+ — Water Consumption Logs + Trigger + Report RPC
-- Su tüketim kayıtları, daily_user_metrics senkronizasyonu
-- ve analiz raporu fonksiyonu.
-- ─────────────────────────────────────────────────────

-- ══════════════════════════════════════════════════════
-- 1. TABLO: water_consumption_logs
-- Her bir su girişi (bardak/şişe/matara) ayrı satır.
-- ══════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS public.water_consumption_logs (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  amount_ml     INT NOT NULL CHECK (amount_ml > 0),
  label         TEXT NOT NULL DEFAULT 'Bardak',
  consumed_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Performans indexleri
CREATE INDEX IF NOT EXISTS idx_wcl_user_date
  ON public.water_consumption_logs(user_id, consumed_at DESC);

CREATE INDEX IF NOT EXISTS idx_wcl_user_day
  ON public.water_consumption_logs(user_id, ((consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE));

-- ══════════════════════════════════════════════════════
-- 2. RLS — water_consumption_logs
-- ══════════════════════════════════════════════════════
ALTER TABLE public.water_consumption_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can SELECT own water logs"
  ON public.water_consumption_logs FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can INSERT own water logs"
  ON public.water_consumption_logs FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can DELETE own water logs"
  ON public.water_consumption_logs FOR DELETE
  USING (auth.uid() = user_id);

-- ══════════════════════════════════════════════════════
-- 3. user_stats — Su hedefi sütunu ekleme
-- ══════════════════════════════════════════════════════
ALTER TABLE public.user_stats
  ADD COLUMN IF NOT EXISTS water_target_ml INT NOT NULL DEFAULT 3000;

-- ══════════════════════════════════════════════════════
-- 4. TRIGGER FUNCTION: sync_water_to_daily_metrics
-- INSERT/DELETE sonrası o günün water_liters toplamını
-- daily_user_metrics'e UPSERT eder.
-- ml → litre dönüşümü: SUM / 1000.0 (numeric division)
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.sync_water_to_daily_metrics()
RETURNS TRIGGER AS $$
DECLARE
  v_user_id      UUID;
  v_date         DATE;
  v_total_liters NUMERIC(4,2);
  v_water_goal   NUMERIC(4,2);
BEGIN
  -- Etkilenen kullanıcı ve gün
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_date := (OLD.consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE;
  ELSE
    v_user_id := NEW.user_id;
    v_date := (NEW.consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE;
  END IF;

  -- O günün toplam ml'sini hesapla ve litre'ye çevir
  SELECT COALESCE(SUM(amount_ml)::NUMERIC / 1000.0, 0.0)::NUMERIC(4,2)
  INTO v_total_liters
  FROM public.water_consumption_logs
  WHERE user_id = v_user_id
    AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_date;

  -- Kullanıcının su hedefini çek (litre cinsinden)
  SELECT COALESCE(water_target_ml, 3000)::NUMERIC / 1000.0
  INTO v_water_goal
  FROM public.user_stats
  WHERE user_id = v_user_id;

  -- Hedef bulunamazsa varsayılan
  IF v_water_goal IS NULL THEN
    v_water_goal := 3.0;
  END IF;

  -- daily_user_metrics'e UPSERT
  INSERT INTO public.daily_user_metrics (user_id, metric_date, water_liters, water_goal)
  VALUES (v_user_id, v_date, v_total_liters, v_water_goal)
  ON CONFLICT (user_id, metric_date)
  DO UPDATE SET
    water_liters = EXCLUDED.water_liters,
    updated_at = now();

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger oluştur
CREATE TRIGGER trg_water_sync_daily_metrics
  AFTER INSERT OR DELETE ON public.water_consumption_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_water_to_daily_metrics();

-- ══════════════════════════════════════════════════════
-- 5. RPC: get_water_report
-- Tek çağrıda tüm rapor verisini JSONB olarak döner.
-- weekly (7 gün), monthly (30 gün), yearly (12 ay),
-- streak, ortalama, toplam, rekor.
-- ══════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION public.get_water_report(p_user_id UUID)
RETURNS JSONB AS $$
DECLARE
  v_today       DATE;
  v_target_ml   INT;
  v_weekly      JSONB;
  v_monthly     JSONB;
  v_yearly      JSONB;
  v_streak      INT := 0;
  v_avg_ml      INT := 0;
  v_total_l     NUMERIC := 0;
  v_record_ml   INT := 0;
  v_check_date  DATE;
  v_has_today   BOOLEAN;
  v_found       BOOLEAN;
BEGIN
  v_today := (now() AT TIME ZONE 'Europe/Istanbul')::DATE;

  -- Kullanıcının su hedefi
  SELECT COALESCE(us.water_target_ml, 3000)
  INTO v_target_ml
  FROM public.user_stats us
  WHERE us.user_id = p_user_id;

  IF v_target_ml IS NULL THEN
    v_target_ml := 3000;
  END IF;

  -- ═══════════════════════════════════════════
  -- WEEKLY: Son 7 gün
  -- ═══════════════════════════════════════════
  WITH days AS (
    SELECT generate_series(v_today - 6, v_today, '1 day'::interval)::DATE AS d
  ),
  totals AS (
    SELECT
      (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE AS ld,
      SUM(amount_ml)::INT AS ml
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE >= v_today - 6
    GROUP BY 1
  )
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'date', d.d,
      'dow', EXTRACT(ISODOW FROM d.d)::INT,
      'consumed', COALESCE(t.ml, 0),
      'target', v_target_ml
    ) ORDER BY d.d
  ), '[]'::jsonb)
  INTO v_weekly
  FROM days d LEFT JOIN totals t ON t.ld = d.d;

  -- ═══════════════════════════════════════════
  -- MONTHLY: Son 30 gün
  -- ═══════════════════════════════════════════
  WITH days AS (
    SELECT generate_series(v_today - 29, v_today, '1 day'::interval)::DATE AS d
  ),
  totals AS (
    SELECT
      (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE AS ld,
      SUM(amount_ml)::INT AS ml
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE >= v_today - 29
    GROUP BY 1
  )
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'date', d.d,
      'consumed', COALESCE(t.ml, 0),
      'target', v_target_ml
    ) ORDER BY d.d
  ), '[]'::jsonb)
  INTO v_monthly
  FROM days d LEFT JOIN totals t ON t.ld = d.d;

  -- ═══════════════════════════════════════════
  -- YEARLY: Son 12 ay (günlük ortalama)
  -- ═══════════════════════════════════════════
  WITH months AS (
    SELECT generate_series(
      date_trunc('month', v_today - interval '11 months')::DATE,
      date_trunc('month', v_today)::DATE,
      '1 month'::interval
    )::DATE AS m
  ),
  avgs AS (
    SELECT
      date_trunc('month', (consumed_at AT TIME ZONE 'Europe/Istanbul'))::DATE AS mo,
      (SUM(amount_ml) / GREATEST(
        COUNT(DISTINCT (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE), 1
      ))::INT AS avg_ml
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND consumed_at >= date_trunc('month', v_today - interval '11 months')
    GROUP BY 1
  )
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'date', ms.m,
      'month', EXTRACT(MONTH FROM ms.m)::INT,
      'consumed', COALESCE(a.avg_ml, 0),
      'target', v_target_ml
    ) ORDER BY ms.m
  ), '[]'::jsonb)
  INTO v_yearly
  FROM months ms LEFT JOIN avgs a ON a.mo = ms.m;

  -- ═══════════════════════════════════════════
  -- AGGREGATE İSTATİSTİKLER
  -- ═══════════════════════════════════════════

  -- Rekor gün (max günlük ml)
  SELECT COALESCE(MAX(sub.day_total), 0)
  INTO v_record_ml
  FROM (
    SELECT SUM(amount_ml)::INT AS day_total
    FROM public.water_consumption_logs
    WHERE user_id = p_user_id
    GROUP BY (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE
  ) sub;

  -- Toplam litre & günlük ortalama
  SELECT
    COALESCE(SUM(amount_ml)::NUMERIC / 1000.0, 0),
    COALESCE(
      CASE
        WHEN COUNT(DISTINCT (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE) > 0
        THEN (SUM(amount_ml) / COUNT(DISTINCT (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE))::INT
        ELSE 0
      END, 0)::INT
  INTO v_total_l, v_avg_ml
  FROM public.water_consumption_logs
  WHERE user_id = p_user_id;

  -- Su serisi (ardışık günler hedefe ulaşmış)
  SELECT EXISTS(
    SELECT 1 FROM public.water_consumption_logs
    WHERE user_id = p_user_id
      AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_today
  ) INTO v_has_today;

  IF v_has_today THEN
    v_check_date := v_today;
  ELSE
    v_check_date := v_today - 1;
  END IF;

  LOOP
    SELECT EXISTS(
      SELECT 1 FROM public.water_consumption_logs
      WHERE user_id = p_user_id
        AND (consumed_at AT TIME ZONE 'Europe/Istanbul')::DATE = v_check_date
      HAVING SUM(amount_ml) >= v_target_ml
    ) INTO v_found;

    IF NOT v_found THEN EXIT; END IF;
    v_streak := v_streak + 1;
    v_check_date := v_check_date - 1;
  END LOOP;

  -- ═══════════════════════════════════════════
  -- SONUÇ
  -- ═══════════════════════════════════════════
  RETURN jsonb_build_object(
    'weekly', v_weekly,
    'monthly', v_monthly,
    'yearly', v_yearly,
    'streak_days', v_streak,
    'average_ml', v_avg_ml,
    'total_litres', ROUND(v_total_l, 1),
    'record_ml', v_record_ml
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
