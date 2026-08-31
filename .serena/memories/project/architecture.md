# Just One+ — Proje Yapısı & Mimari Kararlar

## Tasarım Vizyonu
- **Ana renkler:** Pure Black (#000000) + Pure White (#FFFFFF)
- **Accent (sadece focus/vurgu):** Midnight Blue (#00072D)
- **Font:** Outfit (başlıklar) + Inter (gövde)
- **Tema:** Sadece dark mode — `AppTheme.darkTheme`

## Feature Yapısı
- Onboarding akışı `lib/features/auth/` altında (onboarding = auth flow parçası)
- `lib/features/onboarding/` dizini SİLİNDİ

## State Management
- Riverpod (`StateNotifier` pattern)
- `authControllerProvider` → `AuthController` → **Gerçek Supabase Auth** (signUp, verifyOTP, signIn, resendOTP, logout)
- `AuthState` + `AuthStatus` enum (initial, loading, authenticated, unauthenticated, otpSent, otpVerified, error)
- `registrationControllerProvider` → `RegistrationController` → 7 adımlık kayıt akışı state yönetimi
- `profileRepositoryProvider` → `ProfileRepository` → profiles + user_stats CRUD

## Veritabanı (Supabase)
- `public.profiles` — Temel kullanıcı bilgileri (auth.users FK, onboarding_completed flag)
- `public.user_stats` — Biometrik & fitness verileri (boy, kilo, seviye, hedef, müsaitlik, ekipman)
- RLS: `auth.uid() = id/user_id` — en sıkı güvenlik
- Trigger: `on_auth_user_created` → otomatik boş profil oluşturma

## Routing
- GoRouter — `AppRoutes` sabitleri + `refreshListenable` pattern
- İlk rota: `/` → `OnboardingScreen`
- Auth redirect guard: role bazlı yönlendirme
  - `admin` → `/admin-dashboard` → `AdminDashboardScreen`
  - `member` → `/member-home` → `MemberHomeScreen`
- `_AuthRouterNotifier` — auth state → ChangeNotifier köprüsü
- `appRouterProvider` — Riverpod Provider (stabil GoRouter instance)

## Feature Yapısı (Güncel)
- `lib/features/auth/` — Onboarding + Auth akışı
- `lib/features/admin/presentation/screens/` — Admin dashboard (mock)
- `lib/features/member/presentation/screens/` — Member home (mock)

## Auth Akışı (Gerçek Supabase)
- Mock login **kaldırıldı** — gerçek Supabase Auth aktif
- Kayıt: signUp → OTP email → verifyOTP → 7 adımlık onboarding → member home
- Giriş: signInWithPassword → profil kontrolü (onboarding_completed) → yönlendirme
- signIn() Future<bool> döner (exception fırlatmaz) — UI dönüş değerine göre hata/başarı gösterir
- AuthBottomSheet login akışında sheet açık kalır, başarıda pop → GoRouter redirect otomatik yönlendirir
- Splash: Supabase session restore + profil durumu kontrolü

## Önemli Paketler
- `smooth_page_indicator` — onboarding PageView indicator
- `cached_network_image` — network image caching
- `supabase_flutter` — backend
- `go_router` — routing
- `flutter_riverpod` — state management
- `google_fonts` — tipografi

## Flutter Binary Path
- `/Users/serkan/development/flutter/bin/flutter` (PATH'te değil)
