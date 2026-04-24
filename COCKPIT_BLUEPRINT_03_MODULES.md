# Just One+ Cockpit — Bölüm 3: Panel Modülleri ve Ekran Haritası

> **Faz 11.0** | Baş Mimar: AI | Tarih: 2026-04-24
> Blueprint serisinin 3. bölümü: Cockpit panel modülleri, sayfa yapısı ve tech stack.

---

## Tech Stack

| Katman | Teknoloji | Açıklama |
|---|---|---|
| Framework | Next.js 14+ (App Router) | SSR + SSG + API Routes |
| Dil | TypeScript (strict) | Tip güvenliği |
| UI | React 18+ | Bileşen tabanlı |
| Stil | TailwindCSS 3+ | Utility-first CSS |
| State | Zustand veya React Query | Sunucu ve istemci state |
| Backend | Supabase | Auth + DB + Storage + Realtime |
| Form | React Hook Form + Zod | Validasyon |
| Tablo | TanStack Table | Data grid |
| Grafik | Recharts | Raporlama grafikleri |
| Deploy | Vercel | CI/CD otomatik |

---

## Cockpit Sidebar Navigasyon Yapısı

```
📊 Dashboard (Ana Sayfa)
👥 Kullanıcı Yönetimi
   ├── Üye Listesi
   ├── Üye Detay / Düzenle
   └── Rol Yönetimi
🏋️ Egzersiz Kütüphanesi
   ├── Egzersiz Listesi (CRUD)
   ├── Egzersiz Ekle / Düzenle
   ├── Kas Haritası Yönetimi
   └── Ekipman Yönetimi
📋 Antrenman Yönetimi
   ├── Antrenman Şablonları
   ├── Şablon Oluştur / Düzenle
   └── Set / Tekrar / Süre Editörü
📨 Antrenman Atamaları
   ├── Atama Listesi
   ├── Yeni Atama Oluştur
   └── Atama Durumu Takibi
🏠 Ana Sayfa (Vitrin) Yönetimi
   ├── Featured Content Listesi
   └── Banner / Öne Çıkan Ekle
⚙️ Sistem Ayarları
```

---

## Modül A: Dashboard (Cockpit Ana Sayfa)

**Amaç:** Tüm sistemin kuş bakışı görünümü.

### Kartlar:
- **Toplam Üye Sayısı** — Aktif / Pasif breakdown
- **Aktif Antrenman Sayısı** — Bu hafta yapılan toplam seans
- **Bekleyen Atamalar** — Okunmamış antrenman atamaları
- **Egzersiz Kütüphanesi** — Toplam egzersiz sayısı
- **Günün Featured İçeriği** — Aktif vitrin öğesi

### Mini Grafikler:
- Son 7 gün antrenman aktivitesi (bar chart)
- Üyelik dağılımı (pie chart: free/digital/premium/vip)

---

## Modül B: Kullanıcı Yönetimi

### B.1 Üye Listesi Sayfası
- **Tablo Kolonları:** Avatar, Ad Soyad, E-posta, Rol, Üyelik Tipi, Durum (Aktif/Pasif), Son Giriş, İşlemler
- **Filtreler:** Rol (member/trainer/admin), Üyelik tipi, Aktiflik durumu
- **Arama:** İsim veya e-posta ile
- **İşlemler:** Düzenle, Deaktive Et, Sil

### B.2 Üye Detay Sayfası
- Kişisel bilgiler formu (ad, e-posta, telefon, cinsiyet, doğum tarihi)
- Üyelik bilgileri (tip, başlangıç/bitiş, kalan gün)
- Bildirim tercihleri
- Ölçüm geçmişi (tablo)
- Antrenman geçmişi (tablo)
- Su tüketim özeti

---

## Modül C: Egzersiz Kütüphanesi

### C.1 Egzersiz Listesi
- **Tablo:** Thumbnail, Ad, Hedef Kas (Türkçe), Ekipman, Tip, Durum, İşlemler
- **Filtreler:** Kas grubu, ekipman, tip (Kuvvet/Kardiyo/İzometrik)
- **Toplu İşlem:** Seçilenleri yayından kaldır

### C.2 Egzersiz Formu (Ekle/Düzenle)
- Ad (İngilizce)
- Hedef kas (dropdown — muscle_aliases'den)
- İkincil kaslar (multi-select)
- Ekipman (dropdown — equipment tablosundan)
- Egzersiz tipi (radio: Kuvvet/Kardiyo/İzometrik/Esneklik)
- Talimatlar TR (sıralı adım editörü)
- Talimatlar EN (sıralı adım editörü)
- Thumbnail yükleme (Supabase Storage)
- GIF yükleme (Supabase Storage)
- Alternatif egzersizler (multi-select search)

### C.3 Kas Haritası Yönetimi
- muscle_aliases tablosunu CRUD ile yönet
- raw_key → resolved_key → TR/EN isim eşleşmeleri
- Engagement yüzdeleri

### C.4 Ekipman Yönetimi
- equipment tablosunu CRUD ile yönet
- Sıralama (drag & drop)

---

## Modül D: Antrenman Yönetimi

### D.1 Antrenman Şablon Listesi
- **Tablo:** Kapak, Başlık, Süre, Zorluk, Egzersiz Sayısı, Oluşturan, İşlemler
- **Filtreler:** Zorluk, süre aralığı

### D.2 Antrenman Şablon Oluştur/Düzenle
- Başlık, alt başlık, kapak görseli
- Tahmini süre (dk), zorluk seviyesi
- **Egzersiz Sıralayıcı (Drag & Drop):**
  - Egzersiz ekle (kütüphaneden arama)
  - Her egzersiz için: set sayısı, tekrar, ağırlık, dinlenme süresi, eğitmen notu
  - Superset gruplandırma
  - Drop set işaretleme
- Önizleme modu

### D.3 Set/Tekrar/Süre Mantığı
- **Kuvvet:** Set × Tekrar × Ağırlık (kg)
- **Kardiyo:** Süre (saniye/dakika)
- **İzometrik:** Süre (saniye) — ağırlık opsiyonel
- **Esneklik:** Süre (saniye)

---

## Modül E: Antrenman Atamaları

### E.1 Atama Listesi
- **Tablo:** Antrenman Adı, Atanan Üye, Atayan, Tarih, Okundu mu?, Tamamlandı mı?
- **Filtreler:** Durum (okunmamış/okunmuş/tamamlanmış), tarih aralığı

### E.2 Yeni Atama
- Antrenman seç (şablonlardan)
- Üye seç (tek/çoklu)
- Not ekle
- Tarihlendirme (hemen / planla)

---

## Modül F: Ana Sayfa (Vitrin) Yönetimi

### F.1 Featured Content Listesi
- **Tablo:** Kapak, Başlık, Tip (Makale/Video/Antrenman), Durum, Sıralama, Tarih Aralığı
- Drag & drop sıralama
- Aktif/pasif toggle

### F.2 Featured Content Formu
- Başlık, alt başlık
- İçerik tipi (article/video/workout)
- Kapak görseli yükleme
- Hedef URL (opsiyonel)
- Yayın tarihi aralığı (başlangıç/bitiş)
- Sıralama

---

## Modül G: Sistem Ayarları

- **Genel Ayarlar:** Uygulama adı, varsayılan dil, varsayılan su hedefi
- **Bildirim Ayarları:** Push notification şablonları
- **Hukuki Metinler:** Aydınlatma metni, açık rıza metni (KVKK) — Markdown editör
- **Admin Kullanıcı Yönetimi:** Admin/trainer hesapları

> **Sonraki:** `COCKPIT_BLUEPRINT_04_INSIGHTS.md` → Mimarın stratejik önerileri ve gelecek modülleri
