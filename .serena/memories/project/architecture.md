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
- GoRouter — `AppRoutes` sabitleri
- İlk rota: `/` → `OnboardingScreen`
- Auth sonrası: `/home`

## Önemli Paketler
- `smooth_page_indicator` — onboarding PageView indicator
- `cached_network_image` — network image caching
- `supabase_flutter` — backend
- `go_router` — routing
- `flutter_riverpod` — state management
- `google_fonts` — tipografi

## Flutter Binary Path
- `/Users/serkan/development/flutter/bin/flutter` (PATH'te değil)
