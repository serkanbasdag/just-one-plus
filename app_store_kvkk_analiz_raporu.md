# App Store + KVKK Teknik Uyum Analizi Raporu

Proje kaynak kodları, `package.json` / `pubspec.yaml`, veritabanı şemaları, konfigürasyon ve izin dosyaları üzerinde yapılan detaylı teknik analiz sonucu aşağıda sunulmuştur. 

Projede hiçbir dosya değiştirilmemiş ve analiz tamamen mevcut mimari üzerinden yapılmıştır.

---

## 1. UYGULAMANIN GENEL YAPISI

| Alan | Tespit |
| :--- | :--- |
| **App adı** | Just One+ (`pubspec.yaml` ve `Info.plist`) |
| **Mobile framework** | Flutter (`pubspec.yaml` `sdk: flutter`) |
| **Frontend** | Flutter |
| **Backend** | Supabase (`supabase_flutter` paketi) |
| **Database** | PostgreSQL (Supabase `supabase/migrations/`) |
| **Authentication** | Supabase Auth (`lib/features/auth/data/datasources/auth_remote_datasource.dart`) |
| **Hosting** | Supabase (API & DB) & Firebase (FCM) |
| **Önemli servisler** | Supabase, Firebase Cloud Messaging, Firebase Crashlytics |

---

## 2. KULLANICI HESABI VE AUTHENTICATION ANALİZİ

### Authentication
* **Registration:** E-posta ve şifre ile (8 haneli OTP doğrulama gönderiliyor).
* **Login:** E-posta ve şifre ile.
* **Social Login:** Koddan **tespit edilemedi**. Apple Sign-In, Google veya Facebook SDK'ları (`pubspec.yaml`) projede mevcut değil.
* **Logout:** Mevcut. `lib/features/auth/presentation/providers/auth_provider.dart` içinde `signOut()` metodu ile yapılıyor.
* **Password Reset:** Mevcut (E-posta ile 8 haneli Recovery OTP gönderiliyor).
* **Account Deletion:** Uygulama içinde mevcut. (`lib/features/settings/presentation/screens/account_management_screen.dart` sayfasından yapılıyor).

### Account Deletion
* **Uygulama içinde mevcut mu?** Evet.
* **Web üzerinden mevcut mu?** Koddan tespit edilemedi.
* **Hangi endpoint/function kullanılıyor?** Supabase RPC: `delete_own_account`
* **Hangi database kayıtları siliniyor?** Veritabanındaki `ON DELETE CASCADE` constraint'leri sayesinde (`20260729_fix_fk_cascade_for_account_deletion.sql`); profil bilgileri, su tüketimleri, antrenmanlar, istatistikler ve cihaz token'ları tamamen siliniyor.
* **Hangi kayıtlar silinmiyor?** `anonymous_feedback` tablosundaki kayıtlar `ON DELETE SET NULL` yöntemiyle anonimleştirilerek sistemde kalıyor.
* **Kullanıcı hesabı silindikten sonra geri getirilebilir mi?** Hayır, hard delete kullanıldığı için kalıcı olarak siliniyor.

---

## 3. TOPLANAN KİŞİSEL VERİLER

| Veri | Toplanıyor mu? | Nerede toplanıyor? | Neden kullanılıyor? | Saklandığı yer | Üçüncü tarafa aktarılıyor mu? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Ad / Soyad** | Evet | `profiles` tablosu | Profil gösterimi | Supabase DB | Hayır (Koddan tespit edilemedi) |
| **E-posta** | Evet | Supabase Auth / `profiles` | Kimlik doğrulama, iletişim | Supabase Auth | Hayır |
| **Telefon** | Evet | `profiles` (`allow_calls`, `allow_sms`) | İletişim / Bildirimler | Supabase DB | Hayır |
| **Doğum Tarihi** | Evet | `profiles` tablosu | Yaş hesaplama, biometrik hedef | Supabase DB | Hayır |
| **Cinsiyet** | Evet | `profiles` tablosu | Kalori/Vücut hesaplamaları | Supabase DB | Hayır |
| **Kullanıcı Avatarı** | Evet | `profiles` (`avatar_url`) | Profil gösterimi | Supabase DB | Hayır |
| **GPS / Konum** | Hayır | Tespit edilemedi | - | - | - |
| **Antrenman Yeri** | Evet | `user_workouts` (gym/home) | Kategori/Filtreleme | Supabase DB | Hayır |
| **Boy / Kilo** | Evet | `user_stats` tablosu | Fitness/Biometrik veri | Supabase DB | Hayır |
| **Fitness Seviyesi/Hedefi**| Evet | `user_stats` tablosu | Antrenman programı | Supabase DB | Hayır |
| **Su Tüketimi** | Evet | `water_consumption_logs` | Sağlık takibi | Supabase DB | Hayır |
| **Antrenman Verileri** | Evet | `timer_sessions`, `user_workouts` | Kullanıcı performansı takibi | Supabase DB | Hayır |
| **Push Token** | Evet | `device_tokens` tablosu | Bildirim gönderme | Supabase DB / FCM| Firebase (Google) |
| **Crash Logs** | Evet | `app_crash_logs` / Crashlytics| Hata tespiti | Supabase/Crashlytics | Firebase (Google) |

> **Apple Health / Google Fit:** Kodda veya `pubspec.yaml`'da `health` veya entegrasyon sağlayan bir paket/izin bulunamadı. Veriler manuel giriliyor gibi görünüyor.

---

## 4. DATABASE ANALİZİ

Veritabanında (`supabase/migrations/`) kullanıcılara ait kişisel veri içeren başlıca tablolar şunlardır:

* **`profiles`**: İsim, soyisim, doğum tarihi, cinsiyet, telefon numarası, avatar (Hesap silinince `CASCADE` ile siliniyor).
* **`user_stats`**: Boy, kilo, ana hedef, egzersiz ekipmanı, fitness seviyesi (Hesap silinince `CASCADE` ile siliniyor).
* **`user_workouts` & `timer_sessions`**: Antrenman ve egzersiz süreleri.
* **`water_consumption_logs`**: Su takibi.
* **`app_crash_logs`**: Uygulama çökme verileri (cihaz ve IP içerebilir).
* **`anonymous_feedback`**: Uygulama geri bildirimleri (Hesap silinince `SET NULL` yapılarak korunuyor).
* **`device_tokens`**: Push notification ID'leri (Hesap silme RPC'sinde açıkça siliniyor).

---

## 5. ÜÇÜNCÜ TARAF SERVİSLER VE SDK'LAR

| Servis | Kullanılıyor mu? | Ne amaçla? | Hangi veri aktarılıyor? | SDK/API | Kritik mi? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Supabase** | Evet | Auth, Database, Storage | Tüm kimlik ve sağlık verileri | `supabase_flutter` | Evet |
| **Firebase Cloud Messaging** | Evet | Push Bildirimleri | Device Token | `firebase_messaging` | Evet |
| **Firebase Crashlytics** | Evet | Crash Raporlama | Cihaz Modeli, OS, Loglar | `firebase_crashlytics`| Hayır |
| **RevenueCat / Stripe** | Hayır | - | - | Tespit edilemedi | - |
| **Google/Apple Sign In** | Hayır | - | - | Tespit edilemedi | - |
| **Meta/Appsflyer/Mixpanel** | Hayır | - | - | Tespit edilemedi | - |

---

## 6. ANALYTICS VE TRACKING

Uygulamanın içerisinde özel bir analitik veya pazarlama "event tracking" kütüphanesi (Örn: Amplitude, Mixpanel, Appsflyer, Meta Pixel) **bulunmamaktadır**. 
Sadece Firebase Crashlytics üzerinden cihaz hataları toplanmakta ve Supabase içindeki `app_crash_logs` tablosuna uygulamanın crash logları kaydedilmektedir.

Apple'ın "App Privacy" (Nutrition Label) kısmında "Crash Data" ve "Performance Data" beyan edilmelidir.

---

## 7. PUSH NOTIFICATION

* **Servis:** Firebase Cloud Messaging (FCM)
* **Token Tutuluyor mu?:** Evet, cihaz token'ı veritabanındaki `device_tokens` tablosunda saklanıyor.
* **İlişki:** Oturum açık olan kullanıcının ID'si ile eşleştirilerek saklanıyor (`user_id`). Oturumu kapatan veya silen kişinin token'ı da siliniyor (`lib/features/auth/presentation/providers/auth_provider.dart -> deleteDeviceToken()`).

---

## 8. KONUM VE CİHAZ İZİNLERİ

`ios/Runner/Info.plist` dosyasına göre istenen izinler:

| Permission | Kullanılıyor mu? | Nerede kullanılıyor? | Neden gerekiyor? | Kullanıcıya açıklama mevcut mu? |
| :--- | :--- | :--- | :--- | :--- |
| **Microphone** | Evet | `NSMicrophoneUsageDescription` | Egzersiz videoları/sesli bildirimler | Evet ("Just One+ egzersiz videoları...") |
| **Calendar** | Evet | `NSCalendarsUsageDescription` | Antrenman takvime kaydetmek için | Evet ("Antrenman programlarınızı...") |
| **Location** | Hayır | - | - | Hayır |
| **Camera / Photos** | Hayır | - | - | Hayır (Native resim yükleme bulunamadı) |
| **Tracking (IDFA)** | Hayır | - | - | Hayır |

---

## 9. ÖDEME VE ABONELİK

Uygulamada bir üyelik yapısı olduğuna dair veritabanı değişkenleri (`subscription_plans`, `user_subscriptions`) ve uygulama içi linkler (`/subscription/paywall`) mevcuttur. 

**Önemli Tespit:** Proje bağımlılıklarında (`pubspec.yaml`) Apple In-App Purchase (IAP), RevenueCat, Stripe veya iyzico gibi native bir ödeme SDK'sı **tespit edilemedi**. 
Eğer uygulama içinde kullanıcılara dijital bir özellik (premium antrenman vs.) satılıyor ve bu işlem harici bir web tarayıcısına/linkine yönlendirilerek yapılıyorsa **Apple tarafından kesinlikle reddedilecektir (Guideline 3.1.1).**

---

## 10. KVKK AÇISINDAN TEKNİK ANALİZ

* **Veri Sorumlusu:** Koddan tespit edilemedi; işletme bilgileriyle belirlenmeli.
* **İşleme Amaçları:** Antrenman/hedef takibi, kişiselleştirilmiş program sunma, iletişim.
* **Hukuki Sebep:** Teknik olarak tespit edilemedi; hukuki değerlendirme (açık rıza/sözleşmenin ifası) gerekir.
* **Veri Aktarımı:** Firebase ve Supabase kullanıldığı için yurt dışına veri aktarımı söz konusudur (Bulut sunucular).
* **Kullanıcı Hakları:** Profil güncelleme, e-posta/telefon/bildirim tercihini (SMS/Email) değiştirme ve hesabı tamamen silme ekranları sistemde yerleşik olarak bulunuyor.

---

## 11. APPLE APP STORE AÇISINDAN ANALİZ

| Konu | Durum | Risk | Öneri |
| :--- | :--- | :--- | :--- |
| **Account Deletion** | Fonksiyon çalışıyor (Cascade delete). | Düşük | Düzgün çalıştığı ve geri döndürülemez olduğu test edilmeli. |
| **Apple Sign-In** | Yok | Düşük | Google/FB ile giriş olmadığı için Apple bunu **zorunlu tutmaz.** Yalnızca E-posta ile giriş serbesttir. |
| **Payments / Subscriptions** | Native IAP veya SDK kodu yok. | **ÇOK YÜKSEK** | Dijital içerik varsa Apple In-App Purchase zorunludur. Dış web'e yönlendirme varsa reject edilir. |
| **Kullanıcı Verileri (App Privacy)**| Sağlık (Boy/Kilo) toplanıyor. | Orta | App Store Connect'te veriler "Sağlık ve Fitness", "İletişim", "Kimlik" olarak net biçimde deklare edilmeli. |
| **İzin Açıklamaları** | Mikrofon ve Takvim var. | Düşük | `Info.plist` metinleri mantıklı. Eksik/yanlış görünmüyor. |

---

## 12. APP STORE CONNECT'TE DOLDURULMASI GEREKENLER

* **Privacy Policy URL:** Yönlendirecek bir web linki girilmelidir.
* **App Privacy:** Ad/Soyad, E-posta, Telefon, Boy/Kilo (Sağlık), Fitness Geçmişi, Cihaz ID (Push token) verilerinin toplanma sebebi belirtilmeli.
* **Support / Marketing URL:** Uygulamanın web sitesindeki iletişim sayfaları verilmeli.
* **Hesap Silme Bilgisi:** Silme butonunun uygulama içindeki yeri Review Notes kısmında tester'a bildirilmelidir.

---

## 13. WEB SİTESİNDE GEREKLİ SAYFALAR

* **Zorunlu:** Gizlilik Politikası, KVKK Aydınlatma Metni, Kullanım Koşulları (EULA).
* **Güçlü şekilde önerilir:** İletişim / Destek sayfası, Hesap Silme İşlemleri (App'e giremeyen kullanıcılar için talep kanalı).
* **İsteğe bağlı:** Çerez Politikası (Uygulama içinde değil web sitesi ziyaretleri için).

---

## 14. EN ÖNEMLİ BÖLÜM: SONUÇ RAPORU

### 🔴 ACİL — APP STORE'A GÖNDERMEDEN ÖNCE YAPILMALI

1. **Ödeme (Payment) Sisteminin Doğrulanması:** Uygulamada premium bir özellik satılıyorsa, Apple IAP SDK'sı kullanılmadığı için uygulamanın reddedilme ihtimali %100'dür. Web'den satın alma yönlendirmesi varsa bu Apple Guideline 3.1.1 ihlalidir.
2. **Crash & Firebase Loglarının Bildirimi:** App Store Connect üzerinden "App Privacy" anketini doldururken Sağlık, İletişim, Kimlik ve Cihaz Diagnostic (Hata logları) verilerini topladığınızı kesinlikle beyan edin.
3. **Apple Account Deletion Testi:** `deleteAccount` foksiyonu (`lib/features/auth/presentation/providers/auth_provider.dart`) ve Supabase RPC'sinin canlı ortamda verileri hard-delete ettiği son kez Apple'a göndermeden önce test edilmelidir.

### 🟠 ÖNEMLİ — YAYINA ALMADAN ÖNCE YAPILMASI ÖNERİLİR

1. **Yurtdışı Veri Aktarımı & KVKK:** Supabase ve Firebase cloud sistemleri kullanıldığı için veriler yurt dışına çıkmaktadır. İlk girişte "Kullanım Koşulları ve KVKK" metnini kabul eden bir "Checkbox" onay mekanizmasının hukuken eklenmesi gerekebilir.
2. **Kamera/Galeri İzinleri:** Profilde Avatar kullanılıyor ancak `Info.plist` içinde Fotoğraf Galerisi izni verilmemiş. Eğer uygulama native galeriden profil resmi seçtiriyorsa `NSPhotoLibraryUsageDescription` izni eklenmelidir, aksi takdirde uygulama resmi seçeceği an çöker.

### 🟢 OPSİYONEL

1. **Sosyal Giriş (Social Login):** Sadece e-posta ile OTP (şifre yerine) çok modern olsa da, Apple Sign-In ve Google Sign-In eklemek üye kayıt dönüşümlerini yüksek oranda artıracaktır.

---

## 15. WEB SİTESİ İÇİN SON LİSTE

| Sayfa | Apple | KVKK | Öneri | Gerekçe |
| :--- | :--- | :--- | :--- | :--- |
| Gizlilik Politikası | Zorunlu | Zorunlu | Zorunlu | App Store Connect review süreci için temel şarttır. |
| KVKK Aydınlatma Metni | - | Zorunlu | Zorunlu | Boy, Kilo ve Telefon gibi kişisel veriler işleniyor. |
| Kullanım Koşulları | Zorunlu | Zorunlu | Zorunlu | Apple EULA (Son Kullanıcı Sözleşmesi) zorunludur. |
| Destek & İletişim | Zorunlu | - | Zorunlu | App Store Connect'te URL verilmelidir. |
| Hesap Silme | Güçlü Öneri| Güçlü Öneri | Güçlü Öneri | Hesabına erişemeyen veya App'i silenler için web talep formu. |
| Çerez Politikası | - | İsteğe Bağlı | İsteğe Bağlı | Sadece Web siteniz için geçerlidir, App için zorunlu değildir. |

---

## 16. BANA SON OLARAK ŞU BİLGİLERİ VER

### Uygulama:
Flutter ile yazılmış, Supabase backend'ine sahip bir fitness/yaşam tarzı uygulamasıdır. E-posta + OTP doğrulama ile çalışır ve kullanıcıların boy, kilo, su tüketimi, fitness hedefleri ile antrenman sürelerini tutar.

### Kullanıcıdan Toplanan Veriler:
Ad, Soyad, Doğum Tarihi, Cinsiyet, Boy, Kilo, Hedef, Egzersiz Ekipmanı, Telefon Numarası, E-posta, Su Tüketimi, Antrenman Kayıtları, Crash ve Push ID.

### Hassas / Özel Nitelikli Olabilecek Veriler:
Boy, Kilo, Cinsiyet, Sağlık verileri (Su tüketimi ve egzersiz kapasitesi verileri).

### Üçüncü Taraf Servisler:
Supabase, Firebase Cloud Messaging, Firebase Crashlytics.

### Authentication:
Supabase Auth (E-posta ve OTP - Tek kullanımlık şifre ile). Sosyal medya hesaplarıyla giriş **yoktur**.

### Account Deletion:
Uygulamanın ayarlar kısmından yapılabilir. Tüm kimlik, antrenman ve sağlık verilerini (Cascade constraint sayesinde) tamamen veritabanından kalıcı olarak (hard delete) siler. (Sadece anonim geri bildirimler hariç tutulur).

### Payment:
Uygulama içinde herhangi bir Native SDK (In-App Purchase, RevenueCat vb.) bulunamamıştır. 

### Analytics / Tracking:
Pazarlama tabanlı spesifik bir kullanıcı davranış takip sistemi (Mixpanel vs.) yoktur. Sadece donanım/yazılım crash logları takip edilir.

### Permissions:
Yalnızca `Mikrofon` (Sesli uyarılar/video için) ve `Takvim` (Antrenmanları kaydetmek için) kullanılmaktadır. GPS, Kamera veya Sağlık (HealthKit) izinleri yoktur.

### Database:
Supabase (PostgreSQL). Profiller, Metrikler, Egzersizler, Abonelikler, Bildirimler ve Crash log tablolarından oluşur ve veriler birbirine `user_id` üzerinden Foreign Key ile çok iyi bağlanmıştır.

### App Store Riskleri:
Premium/Abonelik özellikleri bulunuyorsa ve bunlar Apple ödeme sistemi ile yapılmıyorsa Guideline 3.1.1 maddesinden ötürü kesin ret alınır.

### KVKK Riskleri:
Cloud servisleri kullanıldığı için Yurt Dışı veri aktarımı, Sağlık (Boy/Kilo) verilerinin işlenmesi. İlk girişte "açık rıza / sözleşme" mekanizması uygulamanın akışında (Onboarding) teyit edilmelidir.

### Web Sitesinde Olması Gereken Sayfalar:
Gizlilik Politikası (Zorunlu), KVKK Metni, EULA/Kullanım Koşulları (Zorunlu), İletişim/Destek Sayfası (Zorunlu), Hesap Silme Talep Alanı.

### App Store Connect'te Dikkat Edilmesi Gerekenler:
App Privacy ekranında tüm toplanan sağlık ve kimlik/iletişim verilerinin doğru beyan edilmesi.

### Koddan Tespit Edilemeyenler:
Veri Sorumlusu işletme kimliği, Abonelik/Premium paketlerin uygulamanın içerisinde ödeme sistemine (Native SDK) nasıl bağlandığı. Mevcut kodda ödeme gateway kütüphanesi saptanamamıştır.
