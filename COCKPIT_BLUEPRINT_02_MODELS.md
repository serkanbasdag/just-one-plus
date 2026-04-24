# Just One+ Cockpit — Bölüm 2: Flutter Model ↔ DB Eşleşme Haritası

> **Faz 11.0** | Baş Mimar: AI | Tarih: 2026-04-24
> Blueprint serisinin 2. bölümü: Mobil veri modelleri ve veritabanı eşleşmeleri.

---

## A. ExerciseModel ↔ exercises Tablosu

| Flutter (ExerciseModel) | Supabase (exercises) | Dönüşüm Notu |
|---|---|---|
| `id` (String) | `id` (uuid) | Birebir |
| `name` (String) | `name` (text) | Birebir |
| `target` (String) | `target` (text) | MuscleMapper resolved_key |
| `synergists` (List‹String›) | `secondary_muscles` (text[]) | JSON key: `secondary_muscles` |
| `equipment` (String) | `equipment` (text) | Birebir |
| `exerciseType` (String) | `exercise_type` (text) | snake_case dönüşüm |
| `instructions` (Map‹String,List‹String››) | `instructions_tr` + `instructions_en` (text[]) | Map → ayrı kolonlar |
| `thumbnailUrl` (String?) | `thumbnail_url` (text) | JSON key: `image` veya `thumbnail_url` |
| `gifUrl` (String?) | `gif_url` (text) | Birebir |
| `alternativeExerciseIds` (List‹String›) | `alternative_ids` (uuid[]) | Birebir |

### fromJson Uyumluluk Notları:
- `instructions` alanı Flutter'da `Map<String, List<String>>` formatında, DB'de iki ayrı dizi kolonu olarak tutulacak.
- `image` ve `thumbnail_url` JSON key'leri her ikisi de destekleniyor (fallback pattern).

---

## B. WorkoutSessionModel ↔ workouts + workout_sessions

| Flutter (WorkoutSessionModel) | Supabase Tablosu | Kolon |
|---|---|---|
| `id` | workouts / workout_sessions | `id` |
| `title` | workouts | `title` |
| `subtitle` | workouts | `subtitle` |
| `imageAsset` | workouts | `image_url` (asset → URL dönüşümü) |
| `estimatedMinutes` | workouts | `estimated_minutes` |
| `difficulty` | workouts | `difficulty` |
| `startTime` | workout_sessions | `start_time` |
| `endTime` | workout_sessions | `end_time` |
| `totalVolume` | workout_sessions | `total_volume` |
| `isFromTrainer` | assigned_workouts | `assigned_by IS NOT NULL` |
| `isFavorite` | user_favorites (yeni tablo) | İlişkisel |
| `assignerName` | users (JOIN) | `assigned_by → users.full_name` |
| `assignerRole` | assigned_workouts | `assigner_role` |
| `assignedDate` | assigned_workouts | `assigned_date` |
| `isRead` | assigned_workouts | `is_read` |

### Mimari Not:
Flutter'da tek `WorkoutSessionModel` hem şablon hem de gerçekleşen antrenmanı temsil ediyor. DB'de bunlar `workouts` (şablon) ve `workout_sessions` (gerçekleşen) olarak ayrılmalı.

---

## C. ExerciseWithSets ↔ workout_exercises + workout_sets

| Flutter (ExerciseWithSets) | Supabase | Kolon |
|---|---|---|
| `exercise` | workout_exercises | `exercise_id` (FK) |
| `sets` (List‹WorkoutSetModel›) | workout_sets | 1:N ilişki |
| `supersetGroupId` | workout_exercises | `superset_group_id` |
| `restSeconds` | workout_exercises | `rest_seconds` |
| `trainerNote` | workout_exercises | `trainer_note` |

---

## D. WorkoutSetModel ↔ workout_sets

| Flutter (WorkoutSetModel) | Supabase (workout_sets) | Not |
|---|---|---|
| `id` | `id` | Birebir |
| `setNumber` | `set_number` | Birebir |
| `previousWeight` | `previous_weight` | Ghost data |
| `previousReps` | `previous_reps` | Ghost data |
| `weight` | `weight` | Birebir |
| `reps` | `reps` | Birebir |
| `rpe` | `rpe` | 1-10 arası |
| `isCompleted` | `is_completed` | Birebir |
| `isDropSet` | `is_drop_set` | Birebir |

---

## E. MembershipDetails ↔ users Tablosu

| Flutter (MembershipDetails) | Supabase (users) | Not |
|---|---|---|
| `memberId` | `id` formatlanmış | JOSC-XXXXXXX formatı UI'da |
| `fullName` | `full_name` | Birebir |
| `birthDate` | `birth_date` | Birebir |
| `gender` | `gender` | Birebir |
| `phone` | `phone` | Birebir |
| `email` | `email` | Birebir |
| `membershipType` | `membership_type` | Birebir |
| `isActive` | `is_active` | Birebir |
| `startDate` | `membership_start` | Birebir |
| `endDate` | `membership_end` | Birebir |
| `callNotifications` | `notification_call` | Birebir |
| `smsNotifications` | `notification_sms` | Birebir |
| `emailNotifications` | `notification_email` | Birebir |

---

## F. MuscleMapper ↔ muscle_aliases Tablosu

| Flutter (MuscleMapper) | Supabase (muscle_aliases) | Not |
|---|---|---|
| `_repoAliases` key | `raw_key` | pectoralis major |
| `_repoAliases` value | `resolved_key` | pectorals |
| `_anatomyMap` tuple.$1 | `anatomical_name` | Pectoralis Major |
| `_anatomyMap` tuple.$2 | `turkish_name` | Göğüs |
| `_anatomyMap` tuple.$4 | `engagement_primary` | 40 |
| `_anatomyMap` tuple.$5 | `engagement_secondary` | 15 |

### Seed Data Örneği:
```sql
INSERT INTO muscle_aliases (raw_key, resolved_key, anatomical_name, turkish_name) VALUES
('pectoralis major', 'pectorals', 'Pectoralis Major', 'Göğüs'),
('latissimus dorsi', 'lats', 'Latissimus Dorsi', 'Sırt Kası'),
('gluteus maximus', 'glutes', 'Gluteus Maximus', 'Kalça'),
('biceps brachii', 'biceps', 'Biceps Brachii', 'Biceps'),
('triceps brachii', 'triceps', 'Triceps Brachii', 'Triceps'),
('quadriceps femoris', 'quadriceps', 'Quadriceps Femoris', 'Ön Bacak'),
('deltoid anterior', 'front_delts', 'Anterior Deltoid', 'Ön Omuz'),
('rectus abdominis', 'abs', 'Rectus Abdominis', 'Karın');
```

---

## G. EquipmentModel ↔ equipment Tablosu

| Flutter (EquipmentModel) | Supabase (equipment) | Not |
|---|---|---|
| `id` | `id` | Birebir |
| `name` | `name` | Türkçe görünen ad |
| `imageUrl` | `image_url` | Birebir |
| `filterKey` | `filter_key` | Egzersiz filtreleme |

### Seed Data: 23 ekipman (Barbell, Dambıl, Kablo Makinesi, Vücut Ağırlığı, vb.)

---

## H. WaterEntry ↔ water_entries

| Flutter (WaterEntry) | Supabase (water_entries) | Not |
|---|---|---|
| `id` | `id` | Birebir |
| `amount` | `amount` | ml cinsinden |
| `time` | `created_at` | Birebir |
| `label` | `label` | Bardak/Şişe/Matara |

---

## I. MeasurementRecord ↔ measurements

| Flutter (MeasurementRecord) | Supabase (measurements) | Not |
|---|---|---|
| `date` | `created_at` | Birebir |
| `weight` | `weight` | kg |
| `height` | `height` | cm |
| `age` / `gender` | users tablosundan JOIN | Hesaplama için |
| `bmi` (computed) | — | Frontend'de hesaplanır |
| `bmr` (computed) | — | Frontend'de hesaplanır |

---

## J. Auth Sistemi ↔ Supabase Auth + users

| Flutter (AuthState) | Supabase | Not |
|---|---|---|
| `status` (enum) | Auth session state | Supabase Auth SDK |
| `role` | `users.role` | member / trainer / admin |
| `email` | `auth.users.email` | Supabase Auth |

### Roller ve Erişim Matrisi:

| İşlem | member | trainer | admin |
|---|---|---|---|
| Kendi antrenmanlarını gör | ✅ | ✅ | ✅ |
| Egzersiz kütüphanesini gör | ✅ | ✅ | ✅ |
| Antrenman oluştur | ✅ | ✅ | ✅ |
| Üyeye antrenman ata | ❌ | ✅ | ✅ |
| Egzersiz ekle/düzenle | ❌ | ✅ | ✅ |
| Featured content yönet | ❌ | ❌ | ✅ |
| Kullanıcı yönetimi | ❌ | ❌ | ✅ |
| Sistem ayarları | ❌ | ❌ | ✅ |

> **Sonraki:** `COCKPIT_BLUEPRINT_03_MODULES.md` → Panel modülleri ve Cockpit ekran haritası
