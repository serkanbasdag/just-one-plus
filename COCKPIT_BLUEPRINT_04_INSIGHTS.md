# Just One+ Cockpit — Bölüm 4: Mimarın Stratejik Önerileri (AI Insights)

> **Faz 11.0** | Baş Mimar: AI | Tarih: 2026-04-24
> Blueprint serisinin 4. ve son bölümü: Profesyonel SaaS kokpitinde **kesinlikle olması gereken**
> ama henüz istenmemiş modüller ve stratejik öneriler.

---

## 🔮 Önerilen Gelecek Modülleri

Aşağıdaki modüller, mobil uygulamanın kod tabanını ve vizyonunu analiz ettikten sonra,
profesyonel bir fitness SaaS platformunun yönetim panelinde **kesinlikle olması gerektiğini**
düşündüğüm stratejik ekranlardır.

---

### 1. 📊 Performans Raporları Modülü

**Neden Gerekli:** Mobilde `ExerciseHistory` ve `calculated1RM` (Epley formülü) zaten var.
Bu veriler CMS'te toplanıp eğitmenlere sunulmalı.

**Cockpit Ekranları:**
- **Üye Performans Dashboard:** Seçilen üyenin 1RM progression grafiği, hacim trendi
- **Karşılaştırma:** İki üyeyi veya iki dönemi karşılaştır
- **Egzersiz Bazlı Analiz:** Belirli bir egzersiz için tüm üyelerin progression'ı
- **Toplu Rapor:** PDF/Excel export

**Ek DB Tablosu:**
```
exercise_performance_logs
├── id (uuid, PK)
├── user_id (uuid, FK → users)
├── exercise_id (uuid, FK → exercises)
├── session_id (uuid, FK → workout_sessions)
├── max_weight (numeric)
├── max_volume (numeric)
├── calculated_1rm (numeric)
├── recorded_at (timestamptz)
```

---

### 2. 📈 Kullanıcı Analitikleri Modülü

**Neden Gerekli:** Üyelerin uygulamayı ne sıklıkla kullandığını, hangi saatlerde antrenman
yaptığını bilmek churn'ü önlemek ve engagement'ı artırmak için kritik.

**Cockpit Ekranları:**
- **DAU/WAU/MAU Metrikleri:** Aktif kullanıcı trendleri (çizgi grafik)
- **Antrenman Saat Haritası:** Haftanın hangi günü/saati en yoğun (heatmap)
- **Churn Riski:** 7+ gün giriş yapmayan üyeler listesi (uyarı kartları)
- **Retention Funnel:** Kayıt → İlk antrenman → 7. gün → 30. gün

**Ek DB Tablosu:**
```
user_activity_logs
├── id (uuid, PK)
├── user_id (uuid, FK → users)
├── action (text) — login / workout_start / workout_complete / water_add
├── metadata (jsonb) — ek veri
├── created_at (timestamptz)
```

---

### 3. ✅ Check-in / Giriş Takip Modülü

**Neden Gerekli:** Mobilde `_streakDays` ve haftalık takvim zaten var ama backend'e bağlı değil.
Salon bazlı fiziksel giriş veya dijital check-in takibi yapılmalı.

**Cockpit Ekranları:**
- **Günlük Check-in Listesi:** Bugün giriş yapan üyeler
- **Streak Liderlik Tablosu:** En uzun seri yapan üyeler
- **Check-in Trendleri:** Aylık giriş grafiği
- **Yoklama Raporu:** Belirli bir üyenin son 30 gün giriş geçmişi

**Ek DB Tablosu:**
```
check_ins
├── id (uuid, PK)
├── user_id (uuid, FK → users)
├── check_in_type (text) — 'gym_visit' / 'app_workout' / 'digital'
├── location (text, NULL) — salon adı
├── created_at (timestamptz)
```

---

### 4. 🏆 Gamification ve Quest Yönetimi

**Neden Gerekli:** Mobilde `QuestsScreen`, `StreakScreen` ve `RankingScreen` zaten mevcut.
Bunlar CMS'ten dinamik olarak yönetilmeli.

**Cockpit Ekranları:**
- **Quest Editörü:** Görev oluştur (başlık, açıklama, hedef, ödül XP, süre)
- **Liderlik Tablosu Yönetimi:** Dönem ayarları, puanlama kuralları
- **Rozet Sistemi:** Rozet tanımlama (ikon, isim, kazanım koşulu)
- **Ödül Geçmişi:** Hangi üye hangi ödülü ne zaman kazandı

**Ek DB Tabloları:**
```
quests                          quest_completions
├── id (uuid, PK)               ├── id (uuid, PK)
├── title (text)                 ├── quest_id (uuid, FK)
├── description (text)           ├── user_id (uuid, FK)
├── target_type (text)           ├── completed_at (timestamptz)
├── target_value (int)
├── reward_xp (int)
├── starts_at (timestamptz)
├── ends_at (timestamptz)
├── is_active (boolean)

badges                          user_badges
├── id (uuid, PK)               ├── id (uuid, PK)
├── name (text)                  ├── badge_id (uuid, FK)
├── icon_url (text)              ├── user_id (uuid, FK)
├── condition (jsonb)            ├── earned_at (timestamptz)
```

---

### 5. 🔔 Bildirim Merkezi

**Neden Gerekli:** Push notification, uygulama içi bildirim ve e-posta kampanyaları
merkezi bir panelden yönetilmeli.

**Cockpit Ekranları:**
- **Bildirim Oluştur:** Başlık, mesaj, hedef kitle (tümü/segment/tekil), zamanlama
- **Bildirim Geçmişi:** Gönderilen bildirimler, açılma oranları
- **Şablon Yönetimi:** Tekrar kullanılabilir bildirim şablonları

**Ek DB Tablosu:**
```
notifications
├── id (uuid, PK)
├── title (text)
├── body (text)
├── target_type (text) — 'all' / 'segment' / 'user'
├── target_ids (uuid[])
├── sent_at (timestamptz)
├── created_by (uuid, FK → users)
```

---

### 6. 🐛 Hata ve Geri Bildirim Logları

**Neden Gerekli:** Üyelerin karşılaştığı hataları ve geri bildirimlerini panelde görmek,
hızlı müdahale için kritik.

**Cockpit Ekranları:**
- **Hata Logları:** Son hatalar, frekans, etkilenen kullanıcılar
- **Geri Bildirim Kutusu:** Üye mesajları, durum takibi (açık/çözüldü)

**Ek DB Tablosu:**
```
feedback
├── id (uuid, PK)
├── user_id (uuid, FK → users)
├── category (text) — 'bug' / 'suggestion' / 'complaint'
├── message (text)
├── status (text) — 'open' / 'in_progress' / 'resolved'
├── admin_note (text, NULL)
├── created_at (timestamptz)
```

---

### 7. 💧 Su Tüketim Raporları (Admin Görünümü)

**Neden Gerekli:** Mobilde `WaterReportData` ile haftalık/aylık/yıllık su raporları
zaten mevcut. CMS'te bunlar toplu analiz olarak sunulmalı.

**Cockpit Ekranları:**
- **Toplu Hidrasyon Raporu:** Ortalama günlük tüketim, hedefe ulaşma oranı
- **Üye Bazlı Su Analizi:** Seçilen üyenin 30 günlük trendi

---

### 8. 📱 Uygulama Konfigürasyon Paneli

**Neden Gerekli:** Mobil uygulamanın onboarding içerikleri, varsayılan değerler ve
dinamik metinleri CMS'ten yönetilmeli.

**Cockpit Ekranları:**
- **Onboarding Editörü:** Sayfa sırası, başlıklar, görseller (şu an `OnboardingConstants`'ta hardcoded)
- **Hukuki Metin Editörü:** Aydınlatma ve Açık Rıza metinleri (KVKK)
- **Feature Flags:** A/B test ve modül açma/kapama
- **Varsayılan Değerler:** Su hedefi, dinlenme süresi vb.

**Ek DB Tablosu:**
```
app_config
├── id (serial, PK)
├── key (text, UNIQUE) — 'default_water_target', 'default_rest_seconds'
├── value (jsonb)
├── updated_by (uuid, FK → users)
├── updated_at (timestamptz)

legal_documents
├── id (uuid, PK)
├── type (text) — 'aydinlatma' / 'riza' / 'kvkk' / 'terms'
├── content (text) — Markdown
├── version (int)
├── updated_by (uuid, FK → users)
├── updated_at (timestamptz)
```

---

## Önceliklendirme Matrisi

| Modül | Öncelik | Gerekçe |
|---|---|---|
| Dashboard | 🔴 P0 | İlk açılış ekranı |
| Kullanıcı Yönetimi | 🔴 P0 | Temel CRUD |
| Egzersiz Kütüphanesi | 🔴 P0 | İçerik yönetimi |
| Antrenman Yönetimi | 🔴 P0 | Temel iş mantığı |
| Antrenman Atamaları | 🔴 P0 | Eğitmen-üye ilişkisi |
| Featured Content | 🟡 P1 | Ana sayfa vitrini |
| Performans Raporları | 🟡 P1 | Eğitmen değeri |
| Kullanıcı Analitikleri | 🟡 P1 | Churn önleme |
| Check-in Takibi | 🟢 P2 | Fiziksel salon entegrasyonu |
| Gamification | 🟢 P2 | Engagement artırma |
| Bildirim Merkezi | 🟢 P2 | İletişim |
| Hata Logları | 🟢 P2 | Destek |
| Su Raporları (Admin) | 🔵 P3 | Ek analiz |
| Uygulama Konfigürasyon | 🔵 P3 | Dynamic config |

---

## Uygulama Geliştirme Yol Haritası

```
Sprint 1 (Hafta 1-2): Proje kurulum + Auth + Dashboard + Kullanıcı CRUD
Sprint 2 (Hafta 3-4): Egzersiz Kütüphanesi CRUD + Kas/Ekipman Yönetimi
Sprint 3 (Hafta 5-6): Antrenman Şablon Builder + Set/Tekrar Editörü
Sprint 4 (Hafta 7-8): Antrenman Atamaları + Featured Content
Sprint 5 (Hafta 9-10): Performans Raporları + Analitikler
Sprint 6 (Hafta 11-12): Gamification + Bildirimler + Polish
```

---

## Dosya Dizin Yapısı Önerisi (Next.js App Router)

```
cockpit/
├── app/
│   ├── (auth)/login/page.tsx
│   ├── (dashboard)/
│   │   ├── page.tsx                    — Dashboard
│   │   ├── users/page.tsx              — Üye listesi
│   │   ├── users/[id]/page.tsx         — Üye detay
│   │   ├── exercises/page.tsx          — Egzersiz listesi
│   │   ├── exercises/new/page.tsx      — Yeni egzersiz
│   │   ├── exercises/[id]/page.tsx     — Egzersiz düzenle
│   │   ├── workouts/page.tsx           — Antrenman listesi
│   │   ├── workouts/new/page.tsx       — Yeni antrenman
│   │   ├── workouts/[id]/page.tsx      — Antrenman düzenle
│   │   ├── assignments/page.tsx        — Atama listesi
│   │   ├── featured/page.tsx           — Vitrin yönetimi
│   │   ├── reports/page.tsx            — Raporlar
│   │   └── settings/page.tsx           — Ayarlar
│   ├── layout.tsx
│   └── globals.css
├── components/
│   ├── ui/          — Shadcn/UI bileşenleri
│   ├── layout/      — Sidebar, Header, Breadcrumb
│   └── forms/       — Reusable form bileşenleri
├── lib/
│   ├── supabase/    — Client + Server helpers
│   ├── types/       — TypeScript arayüzleri
│   └── utils/       — Yardımcı fonksiyonlar
└── public/
```

---

> **Blueprint Serisi Tamamlandı.**
> 4 dosya: DB Şeması → Model Eşleşme → Panel Modülleri → AI Stratejik Öneriler
