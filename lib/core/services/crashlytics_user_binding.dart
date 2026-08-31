// ─────────────────────────────────────────────────────
// Just One+ — Crashlytics User Binding
// Auth state değişimlerinde Firebase Crashlytics'e
// kullanıcı kimliğini otomatik set eder.
//
// Login  → setUserIdentifier(userId)
// Logout → setUserIdentifier('')
//
// Kullanım: app.dart içinde ref.watch ile aktif edilir.
// ─────────────────────────────────────────────────────

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/supabase_client_provider.dart';

/// Auth state değişimlerini dinleyerek Crashlytics'e
/// kullanıcı kimliğini bind eden provider.
///
/// Kullanım:
/// ```dart
/// // app.dart → build() içinde:
/// ref.watch(crashlyticsUserBindingProvider);
/// ```
final crashlyticsUserBindingProvider = Provider<void>((ref) {
  // Auth state stream'ini dinle
  ref.listen<AsyncValue<AuthState>>(
    authStateChangesProvider,
    (previous, next) {
      next.whenData((authState) {
        final session = authState.session;
        final userId = session?.user.id ?? '';

        FirebaseCrashlytics.instance.setUserIdentifier(userId);

        if (userId.isNotEmpty) {
          debugPrint('🔥 [Crashlytics] User ID set: ${userId.substring(0, 8)}...');
        } else {
          debugPrint('🔥 [Crashlytics] User ID cleared (logout).');
        }
      });
    },
  );

  // İlk başlatmada mevcut kullanıcıyı set et
  final currentUser = ref.read(currentUserProvider);
  if (currentUser != null) {
    FirebaseCrashlytics.instance.setUserIdentifier(currentUser.id);
    debugPrint('🔥 [Crashlytics] Initial user ID set: ${currentUser.id.substring(0, 8)}...');
  }
});
