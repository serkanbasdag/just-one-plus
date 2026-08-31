-- ─────────────────────────────────────────────────────
-- Just One+ — Premium Lig & Oyunlaştırma Ekosistemi
-- Migration 4/5: Seed Data — Rozetler & Efor Katsayıları
-- ─────────────────────────────────────────────────────


-- ══════════════════════════════════════════════════════
-- 1. ROZET TANIMLARI (25 Rozet)
-- ══════════════════════════════════════════════════════

INSERT INTO public.badges (id, display_name, description, icon_name, category, rarity, condition_type, condition_value, points_reward, sort_order, is_repeatable) VALUES

-- ── Zaman Rozetleri ──
('early_bird',       'Erkenci Kuş 🐦',           'Sabah 06:00 öncesi antrenman yaptın.',                  'wb_sunny',          'time',      'common',    'time_before',    '{"hour": 6}'::JSONB,                   5,  1,  FALSE),
('night_owl',        'Gece Kuşu 🦉',             'Gece 22:00 sonrası antrenman yaptın.',                  'nightlight',        'time',      'common',    'time_after',     '{"hour": 22}'::JSONB,                  5,  2,  FALSE),
('weekend_warrior',  'Hafta Sonu Savaşçısı ⚔️',   'Hem Cumartesi hem Pazar antrenman yaptın.',             'shield',            'time',      'common',    'weekend_both',   '{}'::JSONB,                            10, 3,  FALSE),

-- ── Seri Rozetleri ──
('streak_3',         '3 Gün Seri 🔥',             '3 gün üst üste antrenman yaptın.',                     'local_fire_department', 'streak', 'common',    'streak_min',     '{"days": 3}'::JSONB,                   5,  10, FALSE),
('streak_7',         'Haftalık Seri 🔥🔥',         '7 gün üst üste antrenman yaptın.',                     'local_fire_department', 'streak', 'common',    'streak_min',     '{"days": 7}'::JSONB,                   15, 11, FALSE),
('streak_14',        '2 Hafta Seri 🔥🔥🔥',        '14 gün üst üste antrenman yaptın.',                    'local_fire_department', 'streak', 'rare',      'streak_min',     '{"days": 14}'::JSONB,                  25, 12, FALSE),
('streak_30',        'Ay Serisi 💎',               '30 gün üst üste antrenman yaptın. Efsane!',            'diamond',           'streak',    'epic',      'streak_min',     '{"days": 30}'::JSONB,                  50, 13, FALSE),
('streak_100',       'Yüzüncü Gün 👑',            '100 gün üst üste antrenman. Eşsiz disiplin.',          'emoji_events',      'streak',    'legendary', 'streak_min',     '{"days": 100}'::JSONB,                 100,14, FALSE),

-- ── Milestone Rozetleri ──
('first_workout',    'İlk Adım 👶',               'İlk antrenmanını tamamladın. Yolculuk başladı!',        'flag',              'milestone', 'common',    'total_workouts', '{"count": 1}'::JSONB,                  5,  20, FALSE),
('workout_10',       'Düzenli 💪',                 '10 antrenman tamamladın.',                             'fitness_center',    'milestone', 'common',    'total_workouts', '{"count": 10}'::JSONB,                 10, 21, FALSE),
('workout_50',       'Azimli 🏋️',                 '50 antrenman. Azmin zaferi!',                          'military_tech',     'milestone', 'rare',      'total_workouts', '{"count": 50}'::JSONB,                 25, 22, FALSE),
('workout_100',      'Yüzüncü Seans 🎯',          '100 antrenman tamamladın. Artık bir yaşam biçimi.',     'stars',             'milestone', 'epic',      'total_workouts', '{"count": 100}'::JSONB,                50, 23, FALSE),
('workout_365',      'Yıl Boyu ⭐',                '365 antrenman. Bir yıllık tutarlılık.',                'workspace_premium', 'milestone', 'legendary', 'total_workouts', '{"count": 365}'::JSONB,                100,24, FALSE),
('water_master',     'Su Canavarı 💧',             '7 gün üst üste su hedefini karşıladın.',               'water_drop',        'milestone', 'common',    'water_streak',   '{"days": 7}'::JSONB,                   15, 25, FALSE),
('volume_1000',      'Tonaj Avcısı 🏗️',           'Tek seansta 1.000 kg toplam volüm.',                   'construction',      'milestone', 'rare',      'single_volume',  '{"kg": 1000}'::JSONB,                  15, 26, FALSE),
('volume_10000',     'Tonaj Kralı 🏰',             'Tek seansta 10.000 kg toplam volüm. Canavar!',         'castle',            'milestone', 'epic',      'single_volume',  '{"kg": 10000}'::JSONB,                 30, 27, FALSE),
('calorie_500',      'Kalori Yakıcı 🔥',           'Tek seansta 500+ kcal yaktın.',                        'whatshot',          'milestone', 'common',    'single_calories','{"kcal": 500}'::JSONB,                 10, 28, FALSE),
('calorie_1000',     'İnferno 🌋',                 'Tek seansta 1.000+ kcal. Volkan gibi!',                'volcano',           'milestone', 'rare',      'single_calories','{"kcal": 1000}'::JSONB,                25, 29, FALSE),

-- ── Lig Rozetleri ──
('promoted',         'Terfi ⬆️',                   'Bir üst lige terfi ettin!',                            'arrow_upward',      'league',    'common',    'league_promoted','{"count": 1}'::JSONB,                  10, 30, FALSE),
('elite_entry',      'Elit Sınıf 🔷',              'Elit Lig''e ilk kez adım attın.',                      'diamond',           'league',    'rare',      'league_enter',   '{"league": "elit"}'::JSONB,            25, 31, FALSE),
('apex_entry',       'Zirve Fatih 👑',             'Zirve Lig''e ilk kez ulaştın. Efsane!',                'emoji_events',      'league',    'epic',      'league_enter',   '{"league": "zirve"}'::JSONB,           50, 32, FALSE),
('comeback',         'Geri Dönüş 🔄',              'Düştükten sonra tekrar terfi ettin.',                  'replay',            'league',    'rare',      'league_comeback','{"relegated_then_promoted": true}'::JSONB, 20, 33, FALSE),
('measurement_10',   'Vücut Günlüğü 📏',           '10 ölçüm girişi yaptın. Takip gücü!',                 'straighten',        'milestone', 'common',    'total_measurements','{"count": 10}'::JSONB,              10, 34, FALSE),

-- ── Özel Rozetler ──
('diversity_5',      'Çeşitlilik 🎨',              '1 haftada 5 farklı kas grubunu çalıştırdın.',          'palette',           'special',   'rare',      'muscle_diversity','{"groups": 5, "period": "week"}'::JSONB, 20, 40, FALSE),
('consistency_king', 'Tutarlılık Kralı 👑',         '4 hafta üst üste cohort''unda ilk 10''a girdin.',       'workspace_premium', 'special',   'legendary', 'top10_streak',   '{"weeks": 4}'::JSONB,                  50, 41, FALSE),

-- ── Sezon Rozetleri (Tekrarlanabilir) ──
('season_champion',  'Sezon Şampiyonu 🏆',         'Sezon sonunda Zirve Lig''in en iyisi.',                'emoji_events',      'season',    'legendary', 'season_champion','{"league": "zirve", "top": 1}'::JSONB, 100,50, TRUE)

ON CONFLICT (id) DO NOTHING;


-- ══════════════════════════════════════════════════════
-- 2. EGZERSIZ EFOR KATSAYILARI (Kategori Bazlı)
--
-- match_type: 'default' | 'equipment' | 'category'
-- Exercises tablosuna dokunmadan JOIN ile kullanılır.
-- ══════════════════════════════════════════════════════

INSERT INTO public.exercise_effort_config
  (match_type, match_value, base_virtual_weight, effort_multiplier, description)
VALUES
  -- Global default (eşleşme bulunamazsa)
  ('default',    NULL,           0,     1.00, 'Global varsayılan — tüm eşleşmeyen egzersizler'),

  -- Ekipman bazlı katsayılar
  ('equipment',  'bodyweight',   15.0,  1.00, 'Vücut ağırlığı egzersizleri — sanal ağırlık: 15 kg'),
  ('equipment',  'barbell',      0,     1.25, 'Halter egzersizleri — compound odaklı, yüksek efor'),
  ('equipment',  'dumbbell',     0,     1.10, 'Dumbbell egzersizleri — orta-yüksek efor'),
  ('equipment',  'machine',      0,     0.90, 'Makine egzersizleri — stabilizasyon gerektirmez'),
  ('equipment',  'cable',        0,     0.95, 'Kablo egzersizleri — düşük-orta efor'),
  ('equipment',  'kettlebell',   0,     1.15, 'Kettlebell — dinamik, yüksek efor'),
  ('equipment',  'resistance_band', 10.0, 0.85, 'Direnç bandı — düşük efor, sanal ağırlık'),
  ('equipment',  'trx',          12.0,  1.05, 'TRX/Suspension — orta efor, sanal ağırlık'),
  ('equipment',  'foam_roller',  0,     0.50, 'Foam roller — recovery, düşük efor'),
  ('equipment',  'none',         15.0,  0.90, 'Ekipmansız — mat pilates, yoga vb.'),

  -- Kategori bazlı katsayılar (egzersiz türüne göre)
  ('category',   'compound',     0,     1.30, 'Compound hareketler (Squat, Deadlift, Bench, OHP, Row)'),
  ('category',   'isolation',    0,     0.80, 'İzolasyon hareketleri (Bicep Curl, Lateral Raise vb.)'),
  ('category',   'cardio',       0,     1.00, 'Kardiyo egzersizleri'),
  ('category',   'plyometric',   20.0,  1.20, 'Pliometrik (Box Jump, Burpee vb.)'),
  ('category',   'stretching',   0,     0.50, 'Esneme ve mobilite'),
  ('category',   'pilates',      12.0,  0.90, 'Pilates hareketleri — sanal ağırlıklı'),
  ('category',   'yoga',         10.0,  0.85, 'Yoga pozları — sanal ağırlıklı'),
  ('category',   'calisthenics', 18.0,  1.15, 'Kalistenik (Muscle-Up, Handstand vb.)')

ON CONFLICT (match_type, match_value) DO NOTHING;
