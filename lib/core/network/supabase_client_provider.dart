// ─────────────────────────────────────────────────────
// Just One+ — Supabase Client Provider
// Tek noktadan Supabase istemci yönetimi.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase istemcisine erişim sağlayan provider.
/// Tüm DataSource'lar bu provider üzerinden Supabase'e ulaşır.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Mevcut kullanıcı oturumunu dinleyen provider.
/// Auth durumu değişimlerinde otomatik olarak güncellenir.
final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

/// Mevcut oturumdaki kullanıcı bilgisi.
/// Giriş yapılmamışsa null döner (Misafir modu).
final currentUserProvider = Provider<User?>((ref) {
  return Supabase.instance.client.auth.currentUser;
});

/// Kullanıcının misafir (guest) olup olmadığını belirleyen provider.
/// Auth oturumu yoksa true döner.
final isGuestUserProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user == null;
});
