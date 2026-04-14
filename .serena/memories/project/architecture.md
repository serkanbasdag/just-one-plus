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
- `authControllerProvider` → `AuthController` → Supabase email/password auth
- `AuthState` + `AuthStatus` enum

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

## Mock Login (Test Aşaması)
- `admin@test.com` / `123456` → role: admin
- `member@test.com` / `123456` → role: member
- Supabase auth geçici olarak devre dışı (mock mode)

## Önemli Paketler
- `smooth_page_indicator` — onboarding PageView indicator
- `cached_network_image` — network image caching
- `supabase_flutter` — backend
- `go_router` — routing
- `flutter_riverpod` — state management
- `google_fonts` — tipografi

## Flutter Binary Path
- `/Users/serkan/development/flutter/bin/flutter` (PATH'te değil)
