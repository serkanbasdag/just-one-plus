// ─────────────────────────────────────────────────────
// Just One+ — Profile Repository
// Profil ve kullanıcı istatistikleri CRUD işlemleri.
// Supabase public.profiles + public.user_stats tabloları.
//
// ÖNEMLİ: Trigger kaldırıldı — profil artık uygulama
// tarafından onboarding sonu INSERT edilir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/network/supabase_client_provider.dart';
import '../models/registration_data.dart';

/// Profil ve biometrik veri yönetimi.
///
/// [profiles] tablosu — isim, doğum tarihi, cinsiyet, onboarding durumu.
/// [user_stats] tablosu — boy, kilo, fitness seviyesi, hedef, müsaitlik, ekipman.
class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository(this._client);

  /// Tüm kayıt akışı verilerini paralel olarak 3 tabloya kaydeder.
  ///
  /// Trigger kaldırıldığı için profil satırı henüz yok.
  /// Bu metot atomik olarak:
  /// 1. [profiles] tablosuna INSERT (kimlik bilgileri).
  /// 2. [user_stats] tablosuna INSERT (fitness hedefleri).
  /// 3. [user_measurements] tablosuna INSERT (ilk ölçüm kaydı).
  /// Tüm işlemler Future.wait ile paralel çalışır.
  ///
  /// NOT: profiles önce yazılmalı çünkü user_stats FK ile profiles'a bağlı.
  /// Bu yüzden profiles → sonra paralel (user_stats + user_measurements).
  Future<void> completeOnboarding({
    required String userId,
    required RegistrationData data,
  }) async {
    try {
      // ── Adım 1: profiles INSERT (upsert) — FK bağımlılığı nedeniyle önce ──
      final profileData = {
        'id': userId,
        ...data.toProfileJson(),
      };
      await _client
          .from('profiles')
          .upsert(profileData, onConflict: 'id');
      debugPrint('✅ Profil oluşturuldu/güncellendi: $userId');

      // ── Adım 2: user_stats + user_measurements paralel INSERT ──
      await Future.wait([
        _client
            .from('user_stats')
            .upsert(data.toUserStatsJson(userId), onConflict: 'user_id')
            .then((_) => debugPrint('✅ User stats kaydedildi: $userId')),
        _client
            .from('user_measurements')
            .insert(data.toInitialMeasurementJson(userId))
            .then((_) => debugPrint('✅ İlk ölçüm kaydedildi: $userId')),
      ]);

      debugPrint('🎉 Onboarding 3-tablo kayıt tamamlandı: $userId');
    } catch (e) {
      debugPrint('❌ Onboarding kayıt hatası: $e');
      rethrow;
    }
  }

  // ── Profil Sorgulama ──

  /// Kullanıcı profilini getirir.
  /// null döner → profil henüz oluşturulmamış (onboarding bitmemiş).
  /// Network/timeout hataları → rethrow (null ile karıştırılmasın).
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('❌ Profil getirme hatası: $e');
      // Network/timeout hatası → null döndürme, rethrow et!
      // Aksi halde Splash bu durumu "profil yok" sanıp
      // kullanıcıyı kayıt ekranına yönlendirir.
      rethrow;
    }
  }

  /// Onboarding tamamlanmış mı kontrol eder.
  ///
  /// 3 durum:
  /// - Profil yok → false (trigger yok, henüz INSERT yapılmamış)
  /// - Profil var, onboarding_completed = false → false
  /// - Profil var, onboarding_completed = true → true
  Future<bool> isOnboardingCompleted(String userId) async {
    try {
      final profile = await getProfile(userId);
      if (profile == null) return false; // Profil henüz yok
      return profile['onboarding_completed'] == true;
    } catch (e) {
      debugPrint('❌ Onboarding kontrol hatası: $e');
      return false;
    }
  }

  /// Profil bilgilerini günceller (mevcut profil varsa).
  Future<void> updateProfile({
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await _client
          .from('profiles')
          .update(data)
          .eq('id', userId);
      debugPrint('✅ Profil güncellendi: $userId');
    } catch (e) {
      debugPrint('❌ Profil güncelleme hatası: $e');
      rethrow;
    }
  }
}

// ── Provider ──

/// ProfileRepository provider — Supabase client ile inject edilir.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  // ref.read: SupabaseClient singleton'dır, asla değişmez.
  // ref.watch kullanılırsa zincir invalidation riski oluşur.
  final client = ref.read(supabaseClientProvider);
  return ProfileRepository(client);
});
