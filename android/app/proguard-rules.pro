# ─────────────────────────────────────────────────────
# Just One+ — ProGuard & R8 Obfuscation Rules
# ─────────────────────────────────────────────────────

# Flutter Engine & Plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Google Play Services & Firebase
-dontwarn com.google.android.gms.**
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-keep class com.google.firebase.** { *; }

# OkHttp / Supabase Networking
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**
