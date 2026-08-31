-- ─────────────────────────────────────────────────────
-- FIX: PGRST203 — get_season_champion_badges overload ambiguity
-- ─────────────────────────────────────────────────────
-- PATCH migration'da parametresiz bir overload oluşturulmuştu.
-- PostgREST, parametresiz RPC çağrılarında iki overload arasında
-- seçim yapamıyordu (PGRST203 Multiple Choices).
--
-- Çözüm: Parametresiz overload'u DROP et, sadece parametreli
-- (p_user_id UUID DEFAULT auth.uid()) versiyonu kalsın.
-- ─────────────────────────────────────────────────────

-- 1. Parametresiz overload'u kaldır
DROP FUNCTION IF EXISTS public.get_season_champion_badges();

-- 2. Parametreli versiyonu yeniden oluştur (idempotent)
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

-- 3. Yetki ayarı
GRANT EXECUTE ON FUNCTION public.get_season_champion_badges(UUID) TO authenticated;
