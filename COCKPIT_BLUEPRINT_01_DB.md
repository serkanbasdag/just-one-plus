# Just One+ Cockpit — Bölüm 1: Supabase Veritabanı Şeması

> **Faz 11.0** | Baş Mimar: AI | Tarih: 2026-04-24
> Bu döküman 4 parçalı blueprint serisinin 1. bölümüdür.

---

## 1. users

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK, DEFAULT uuid_generate_v4() | Supabase Auth UID |
| email | text | UNIQUE, NOT NULL | E-posta |
| full_name | text | NOT NULL | Ad Soyad |
| avatar_url | text | NULL | Profil fotoğrafı URL |
| phone | text | NULL | Telefon |
| gender | text | NULL | Cinsiyet |
| birth_date | date | NULL | Doğum tarihi |
| role | text | NOT NULL, DEFAULT 'member' | member / trainer / admin |
| membership_type | text | DEFAULT 'free' | free / digital / premium / vip |
| membership_start | timestamptz | NULL | Üyelik başlangıcı |
| membership_end | timestamptz | NULL | Üyelik bitişi |
| is_active | boolean | DEFAULT true | Hesap aktif mi? |
| notification_call | boolean | DEFAULT true | Arama bildirimi |
| notification_sms | boolean | DEFAULT true | SMS bildirimi |
| notification_email | boolean | DEFAULT false | E-posta bildirimi |
| daily_water_target | int | DEFAULT 3000 | Günlük su hedefi (ml) |
| created_at | timestamptz | DEFAULT now() | Oluşturulma |
| updated_at | timestamptz | DEFAULT now() | Güncelleme |

---

## 2. exercises

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Egzersiz ID |
| name | text | NOT NULL | İngilizce ad (Bench Press) |
| target | text | NOT NULL | Birincil kas key (pectorals) |
| secondary_muscles | text[] | DEFAULT '{}' | İkincil kaslar |
| equipment | text | NOT NULL | Ekipman (barbell, dumbbell) |
| exercise_type | text | DEFAULT 'Kuvvet' | Kuvvet / Kardiyo / İzometrik / Esneklik |
| instructions_tr | text[] | DEFAULT '{}' | Türkçe talimatlar |
| instructions_en | text[] | DEFAULT '{}' | İngilizce talimatlar |
| thumbnail_url | text | NULL | Statik kapak görseli |
| gif_url | text | NULL | Animasyon GIF URL |
| alternative_ids | uuid[] | DEFAULT '{}' | Alternatif egzersiz ID'leri |
| is_published | boolean | DEFAULT true | Yayında mı? |
| created_by | uuid | FK → users.id | Oluşturan admin/trainer |
| created_at | timestamptz | DEFAULT now() | Oluşturulma |
| updated_at | timestamptz | DEFAULT now() | Güncelleme |

---

## 3. equipment

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Ekipman ID |
| name | text | NOT NULL | Görünen ad (Türkçe) |
| filter_key | text | NOT NULL, UNIQUE | Filtreleme anahtarı |
| image_url | text | NULL | Ekipman görseli |
| sort_order | int | DEFAULT 0 | Sıralama |

---

## 4. muscle_aliases

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | serial | PK | Otomatik ID |
| raw_key | text | NOT NULL, UNIQUE | Repo anahtarı (pectoralis major) |
| resolved_key | text | NOT NULL | CMS key (pectorals) |
| anatomical_name | text | NOT NULL | Anatomik İngilizce |
| turkish_name | text | NOT NULL | Türkçe karşılık |
| engagement_primary | int | DEFAULT 30 | Birincil katılım % |
| engagement_secondary | int | DEFAULT 10 | İkincil katılım % |

---

## 5. workouts (Antrenman Şablonları)

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Antrenman ID |
| title | text | NOT NULL | Başlık |
| subtitle | text | NULL | Alt başlık |
| image_url | text | NULL | Kapak görseli |
| estimated_minutes | int | DEFAULT 30 | Tahmini süre (dk) |
| difficulty | text | DEFAULT 'Orta Seviye' | Zorluk seviyesi |
| is_template | boolean | DEFAULT false | Sistem şablonu mu? |
| created_by | uuid | FK → users.id | Oluşturan |
| created_at | timestamptz | DEFAULT now() | Oluşturulma |
| updated_at | timestamptz | DEFAULT now() | Güncelleme |

---

## 6. workout_exercises (Pivot: Antrenman ↔ Egzersiz)

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Kayıt ID |
| workout_id | uuid | FK → workouts.id, ON DELETE CASCADE | Hangi antrenman |
| exercise_id | uuid | FK → exercises.id | Hangi egzersiz |
| sort_order | int | NOT NULL | Sıralama |
| superset_group_id | text | NULL | Superset grup ID |
| rest_seconds | int | DEFAULT 90 | Dinlenme süresi (sn) |
| trainer_note | text | NULL | Eğitmen notu |

---

## 7. workout_sets

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Set ID |
| workout_exercise_id | uuid | FK → workout_exercises.id, ON DELETE CASCADE | Egzersiz girişi |
| set_number | int | NOT NULL | Set numarası |
| weight | numeric(6,2) | NULL | Ağırlık (kg) |
| reps | int | NULL | Tekrar sayısı |
| rpe | int | NULL | Zorluk (1-10) |
| is_completed | boolean | DEFAULT false | Tamamlandı mı? |
| is_drop_set | boolean | DEFAULT false | Drop set mi? |
| previous_weight | numeric(6,2) | NULL | Ghost: önceki ağırlık |
| previous_reps | int | NULL | Ghost: önceki tekrar |

---

## 8. assigned_workouts

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Atama ID |
| workout_id | uuid | FK → workouts.id | Atanan antrenman |
| assigned_to | uuid | FK → users.id | Kime atandı |
| assigned_by | uuid | FK → users.id | Kim atadı |
| assigner_role | text | DEFAULT 'Eğitmen' | Atayan rolü |
| assigned_date | timestamptz | DEFAULT now() | Atanma tarihi |
| is_read | boolean | DEFAULT false | Okundu mu? |
| completed_at | timestamptz | NULL | Tamamlanma tarihi |

---

## 9. workout_sessions (Gerçekleşen Antrenmanlar)

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Seans ID |
| user_id | uuid | FK → users.id | Kim yaptı |
| workout_id | uuid | FK → workouts.id, NULL | Şablondan mı? |
| title | text | NOT NULL | Seans başlığı |
| start_time | timestamptz | NOT NULL | Başlangıç |
| end_time | timestamptz | NULL | Bitiş |
| total_volume | numeric(10,2) | DEFAULT 0 | Toplam hacim (kg) |
| source | text | DEFAULT 'manual' | manual / template / trainer |
| created_at | timestamptz | DEFAULT now() | Oluşturulma |

---

## 10. measurements (Vücut Ölçümleri)

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Ölçüm ID |
| user_id | uuid | FK → users.id | Kullanıcı |
| weight | numeric(5,2) | NULL | Kilo (kg) |
| height | numeric(5,2) | NULL | Boy (cm) |
| neck | numeric(5,2) | NULL | Boyun |
| waist | numeric(5,2) | NULL | Bel |
| hip | numeric(5,2) | NULL | Kalça |
| chest | numeric(5,2) | NULL | Göğüs |
| shoulder | numeric(5,2) | NULL | Omuz |
| right_arm / left_arm | numeric(5,2) | NULL | Kol ölçüleri |
| right_thigh / left_thigh | numeric(5,2) | NULL | Bacak ölçüleri |
| right_calf / left_calf | numeric(5,2) | NULL | Baldır ölçüleri |
| created_at | timestamptz | DEFAULT now() | Kayıt tarihi |

---

## 11. water_entries

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | Giriş ID |
| user_id | uuid | FK → users.id | Kullanıcı |
| amount | int | NOT NULL | Miktar (ml) |
| label | text | DEFAULT 'Bardak' | Bardak / Şişe / Matara |
| created_at | timestamptz | DEFAULT now() | Zaman |

---

## 12. featured_content (Ana Sayfa Vitrini)

| Kolon | Tip | Kısıtlamalar | Açıklama |
|---|---|---|---|
| id | uuid | PK | İçerik ID |
| title | text | NOT NULL | Başlık |
| subtitle | text | NULL | Alt başlık (Makale · 5 dk okuma) |
| content_type | text | NOT NULL | article / video / workout |
| image_url | text | NULL | Kapak görseli |
| target_url | text | NULL | Yönlendirme linki |
| sort_order | int | DEFAULT 0 | Sıralama |
| is_active | boolean | DEFAULT true | Aktif mi? |
| starts_at | timestamptz | NULL | Yayın başlangıcı |
| ends_at | timestamptz | NULL | Yayın bitişi |
| created_by | uuid | FK → users.id | Oluşturan |
| created_at | timestamptz | DEFAULT now() | Oluşturulma |

---

## İlişki Diyagramı (ER Özet)

```
users ──┬── 1:N ──→ workouts (created_by)
        ├── 1:N ──→ workout_sessions (user_id)
        ├── 1:N ──→ measurements (user_id)
        ├── 1:N ──→ water_entries (user_id)
        ├── 1:N ──→ assigned_workouts (assigned_to / assigned_by)
        └── 1:N ──→ featured_content (created_by)

workouts ──┬── 1:N ──→ workout_exercises ──→ 1:N ──→ workout_sets
           ├── 1:N ──→ assigned_workouts
           └── 1:N ──→ workout_sessions

exercises ──→ muscle_aliases (target → raw_key → resolved_key)
```

> **Sonraki:** `COCKPIT_BLUEPRINT_02_MODELS.md` → Flutter model ↔ DB eşleşme haritası
