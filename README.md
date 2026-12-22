# Just One+

> A mobile-first fitness and lifestyle app built with Flutter.

Just One+ helps people build consistent workout habits through guided workouts,
timers, progress tracking, activity history, gamification, leagues, and
personalized fitness flows.

**Status:** active beta · **Platform:** iOS and Android · **Maintainer:**
[Serkan Basdag](https://github.com/serkanbasdag)

## What is in this repository?

This is the public mobile client. It includes the Flutter application, UI,
client-side state and data layers, mobile assets, and automated checks.

The production backend, database migrations, operational scripts, production
data, signing material, and service credentials are intentionally maintained
outside this repository.

## Highlights

- Guided workouts and exercise discovery
- Workout timer with audio, haptics, and session summaries
- Activity logs, favorites, routines, and progress views
- Goals, body metrics, badges, leagues, and rankings
- Offline-aware mobile experience
- Firebase notifications and crash reporting
- Supabase-backed authentication and user data with client-safe configuration

## Getting started

### Requirements

- Flutter stable channel
- Dart SDK compatible with [`pubspec.yaml`](pubspec.yaml)
- A Supabase project configured with the required client-side tables and Row
  Level Security policies

### Install and run

```sh
flutter pub get
flutter run \\
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \\
  --dart-define=SUPABASE_ANON_KEY=your-publishable-key
```

Only use a Supabase publishable/anonymous key in the mobile client. Never use a
secret or service-role key in a device build.

### Verify locally

```sh
flutter analyze
flutter test
```

GitHub Actions runs the same checks and scans for high-risk secrets.

## Project structure

```text
lib/
├── app/                 # App shell, routing, theme
├── core/                # Configuration, services, shared infrastructure
├── features/            # Auth, workouts, timer, league, profile, and more
└── shared/              # Reusable widgets and utilities
assets/                  # Fonts, icons, audio, images, animations
test/                    # Flutter tests
```

## Beta status

Just One+ is actively developed and currently tested by a small group of beta
users. The public repository is intended to make the mobile client easier to
inspect, learn from, test, and improve with community feedback.

## Contributing

Bug reports, documentation improvements, UI feedback, and focused mobile-client
pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) and
[SECURITY.md](SECURITY.md) before opening an issue or pull request.

## License

The source code is available under the [MIT License](LICENSE).
