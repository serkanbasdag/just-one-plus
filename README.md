# Just One+

Just One+ is a Flutter mobile fitness and lifestyle app currently in beta.

## Setup

This repository contains the mobile client only. The production Supabase
backend, database migrations, operational scripts, production data, signing
material, and service credentials are maintained privately.

```sh
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://your-project.supabase.co --dart-define=SUPABASE_ANON_KEY=your-publishable-key
```

Never use a Supabase secret or service-role key in this application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For Flutter documentation, see the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
