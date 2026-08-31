# Just One App v2 - Flutter Project Context

This document provides a comprehensive overview of the "Just One App v2" Flutter project. It is designed to help AI assistants (like Gemini) understand the project's current state, architecture, and logic.

## 1. Tech Stack & State Management
- **Flutter SDK**: `>=3.10.0 <4.0.0`
- **State Management & DI**: Riverpod (`flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`)
- **Routing**: GoRouter (`go_router`)
- **Backend & Database**: Supabase (`supabase_flutter`)
- **Push Notifications & Crash Analytics**: Firebase (`firebase_core`, `firebase_messaging`, `firebase_crashlytics`)
- **Local Storage / Offline Cache**: Hive (`hive_flutter`), Shared Preferences (`shared_preferences`)
- **Core UI/UX Packages**: `google_fonts`, `flutter_svg`, `fl_chart` (Charts), `table_calendar`, `lottie` (Animations), `cached_network_image`
- **Beta Feedback System**: `feedback` (BetterFeedback wrapper)

## 2. Folder Structure & Architecture
The project strictly follows a **Feature-First (Feature-Driven) Architecture** combined with Domain-Driven Design (DDD) principles inside each feature.

```text
lib/
├── app/                  # Application root, theme, and router configuration
├── core/                 # Global core functionalities (Config, Constants, Network, Services)
│   ├── services/         # e.g., CrashLoggerService, PushNotificationService
│   └── utils/            
├── features/             # Feature modules (Feature-First pattern)
│   ├── admin/
│   ├── auth/             # Each feature has: data, domain, presentation layers
│   ├── badges/
│   ├── events/
│   ├── health/
│   ├── home/
│   ├── league/
│   ├── member/
│   ├── notifications/
│   ├── profile/
│   ├── settings/
│   ├── splash/
│   ├── timer/
│   └── workout/
└── shared/               # Shared UI widgets, layouts, and utilities
```
Inside a typical feature (e.g., `features/auth`), the structure is:
- **data/**: Models, Repositories implementations, Data sources.
- **domain/**: Entities, Repository interfaces.
- **presentation/**: Screens, Widgets, Providers.

## 3. Core Models & Data Entities
- **UserProfile (`features/profile/data/models/user_profile.dart`)**: Represents the user's profile pulled from the `profiles` table. Key fields include `id`, `firstName`, `lastName`, `membershipType` ('digital' or 'club'), `weightUnit`, `distanceUnit`, and `avatarUrl`.
- **UserEntity / UserModel (`features/auth/...`)**: Core representations of the authenticated user. (Currently in a skeleton/TODO state).
- **NotificationPreferencesModel (`features/settings/...`)**: Minimalist preferences model containing master switches like `pushEnabled` and `inAppGamificationEnabled`.
- **Other Models**: Includes `DailyMetricsModel`, `EventModel`, `LeagueModel`, `WorkoutModel`, etc., scattered across their respective features to map Supabase JSON responses to strongly typed Dart objects.

## 4. Authentication & Security
- **Authentication Flow**: Managed by Supabase Auth. The `AuthRepositoryImpl` communicates with Supabase to handle login, registration, and session token management. Session persistence is automatically handled by the Supabase SDK.
- **User Roles & Memberships**: Differentiated mainly via the `membershipType` field in the `UserProfile` ('digital' vs 'club').
- **Global Error Handling**: A robust triple-layer error catching mechanism intercepts Widget, Platform, and Zone errors, routing them safely to Crashlytics and a custom Supabase crash log table to prevent app crashes and facilitate secure debugging.

## 5. API & Database Connections
- **Primary Backend (Supabase)**: Handles Auth, Database (PostgreSQL), and custom Edge Functions. The app communicates with Supabase via dedicated Repositories (e.g., `ProfileRepository`, `WorkoutRepository`).
- **Secondary Backend (Firebase)**: Used exclusively for FCM (Firebase Cloud Messaging) push notifications and Crashlytics.
- **Offline Capabilities**: Hive is used for offline caching (e.g., `Hive.initFlutter()`), ensuring the app remains responsive even with poor network conditions.

## 6. Current Progress & Pending Tasks
### Completed
- Zoned error handling, crash logging (Crashlytics + Supabase), and failsafe initialization.
- App architecture setup (Feature-First) and Riverpod State Management structure.
- Routing implementation with GoRouter.
- Push Notifications (FCM) integration, including background handlers and cold start logic.
- Theming setup (Premium Dark Mode exclusively) and UI boilerplate.
- BetterFeedback integration for beta testers to send screenshots and reports.

### Pending Tasks & Known Issues
- **TODOs in Auth**: `UserModel` and `UserEntity` require full implementation (currently placeholder files). `AuthRepositoryImpl` needs its methods wired up to Supabase endpoints.
- **UI & Feature Completion**: Wiring up the data layer to the presentation screens across various features (Workout, League, Badges).
- **Memory/Performance Optimizations**: "OOM Fixes" have been implemented (e.g., limiting image cache, disabling runtime Google Fonts fetching, suppressing layout overflow error spam), but continuous monitoring of memory leaks is required.
