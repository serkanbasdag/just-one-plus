// ─────────────────────────────────────────────────────
// Just One+ — Membership Service (Supabase-Powered)
// Clean Architecture: UI → Controller → Service → DB
// Gerçek Supabase bağlantısı — mock veri kaldırıldı.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_client_provider.dart';
import 'profile_stats_repository.dart';

// ═══════════════════════════════════════════════════
// MODELler
// ═══════════════════════════════════════════════════

/// Üyelik bilgilerini tutan model.
/// `copyWith` ile immutable güncelleme yapılır.
class MembershipDetails {
  final String memberId;
  final String fullName;
  final DateTime birthDate;
  final String gender;
  final String phone;
  final String email;
  final String membershipType;
  final bool isActive;
  final DateTime startDate;
  final DateTime endDate;
  final bool callNotifications;
  final bool smsNotifications;
  final bool emailNotifications;

  const MembershipDetails({
    required this.memberId,
    required this.fullName,
    required this.birthDate,
    required this.gender,
    required this.phone,
    required this.email,
    required this.membershipType,
    required this.isActive,
    required this.startDate,
    required this.endDate,
    this.callNotifications = true,
    this.smsNotifications = true,
    this.emailNotifications = false,
  });

  MembershipDetails copyWith({
    String? fullName,
    DateTime? birthDate,
    String? gender,
    String? phone,
    String? email,
    bool? callNotifications,
    bool? smsNotifications,
    bool? emailNotifications,
  }) {
    return MembershipDetails(
      memberId: memberId,
      fullName: fullName ?? this.fullName,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      membershipType: membershipType,
      isActive: isActive,
      startDate: startDate,
      endDate: endDate,
      callNotifications: callNotifications ?? this.callNotifications,
      smsNotifications: smsNotifications ?? this.smsNotifications,
      emailNotifications: emailNotifications ?? this.emailNotifications,
    );
  }

  /// Dijital üyelik mi?
  bool get isDigital => membershipType == 'Dijital Üyelik';

  /// Üyelik bitimine kalan gün sayısı.
  int get remainingDays {
    final diff = endDate.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 0;
  }

  /// Üyelik ilerleme oranı (0.0 – 1.0).
  double get progressRatio {
    final total = endDate.difference(startDate).inDays;
    final elapsed = DateTime.now().difference(startDate).inDays;
    if (total <= 0) return 1.0;
    final ratio = elapsed / total;
    return ratio.clamp(0.0, 1.0);
  }
}

/// Üyelik ekranı durum yönetimi.
class MembershipState {
  final MembershipDetails? details;
  final bool isLoading;
  final String? errorMessage;

  const MembershipState({
    this.details,
    this.isLoading = false,
    this.errorMessage,
  });

  MembershipState copyWith({
    MembershipDetails? details,
    bool? isLoading,
    String? errorMessage,
  }) {
    return MembershipState(
      details: details ?? this.details,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// ═══════════════════════════════════════════════════
// SERVİS KATMANI — Supabase Entegrasyonu
// ═══════════════════════════════════════════════════

/// Üyelik verilerini Supabase'den sağlayan servis katmanı.
class MembershipService {
  final SupabaseClient _client;
  final Ref _ref;

  MembershipService(this._client, this._ref);

  /// Supabase'den üyelik bilgilerini çeker.
  /// `profiles` tablosu + Auth e-posta birleştirilerek `MembershipDetails` oluşturulur.
  Future<MembershipDetails> getMembershipDetails() async {
    try {
      // Profil verisini currentProfileProvider'dan al (cache-friendly)
      final profile = await _ref.read(currentProfileProvider.future);
      final authUser = _client.auth.currentUser;
      final email = authUser?.email ?? '';

      // Üyelik tipi etiketleme
      final typeLabel = profile.membershipType == 'club'
          ? 'Kulüp Üyelik'
          : 'Dijital Üyelik';

      // Başlangıç tarihi: created_at veya şu an
      final startDate = profile.createdAt ?? DateTime.now();

      // Bitiş tarihi: membership_end_date veya başlangıçtan 1 yıl sonra
      final endDate = profile.membershipEndDate ??
          startDate.add(const Duration(days: 365));

      // Cinsiyet etiketleme (DB → UI)
      String genderLabel;
      switch (profile.gender) {
        case 'male':
          genderLabel = 'Erkek';
          break;
        case 'female':
          genderLabel = 'Kadın';
          break;
        case 'prefer_not_to_say':
        case 'other':  // geriye uyumluluk
          genderLabel = 'Belirtmek İstemiyorum';
          break;
        default:
          genderLabel = profile.gender ?? 'Belirtilmemiş';
      }

      return MembershipDetails(
        memberId: 'JOSC-${profile.shortId}',
        fullName: profile.fullName,
        birthDate: profile.dateOfBirth ?? DateTime(2000, 1, 1),
        gender: genderLabel,
        phone: profile.phoneNumber ?? '',
        email: email,
        membershipType: typeLabel,
        isActive: true,
        startDate: startDate,
        endDate: endDate,
        callNotifications: profile.allowCalls,
        smsNotifications: profile.allowSms,
        emailNotifications: profile.allowEmail,
      );
    } catch (e, stack) {
      debugPrint('[MembershipService] getMembershipDetails hatası: $e');
      debugPrint('[MembershipService] Stack: $stack');
      rethrow;
    }
  }

  /// İletişim bilgilerini ve bildirim tercihlerini Supabase'e günceller.
  /// Sadece değişen alanları PATCH eder — tüm profili ezmez.
  /// E-posta değişikliği varsa Auth API üzerinden günceller.
  Future<({bool success, bool emailChanged})> updateContactInfo({
    required String phone,
    required String email,
    required bool callNotifications,
    required bool smsNotifications,
    required bool emailNotifications,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return (success: false, emailChanged: false);

      // 1. Profiles tablosunu güncelle (telefon + bildirim tercihleri)
      await _client.from('profiles').update({
        'phone_number': phone.isNotEmpty ? phone : null,
        'allow_calls': callNotifications,
        'allow_sms': smsNotifications,
        'allow_email': emailNotifications,
      }).eq('id', userId);

      // 2. E-posta değiştiyse Auth API ile güncelle (onay maili gönderilir)
      bool emailChanged = false;
      final currentEmail = _client.auth.currentUser?.email ?? '';
      if (email.isNotEmpty && email.trim() != currentEmail) {
        await _client.auth.updateUser(
          UserAttributes(email: email.trim()),
        );
        emailChanged = true;
        debugPrint('📧 E-posta değişikliği Auth API ile gönderildi → $email');
      }

      // Cache'i yenile — sonraki okumalarda güncel veri gelsin
      _ref.invalidate(currentProfileProvider);

      debugPrint('✅ İletişim bilgileri güncellendi');
      return (success: true, emailChanged: emailChanged);
    } catch (e) {
      debugPrint('❌ İletişim güncelleme hatası: $e');
      return (success: false, emailChanged: false);
    }
  }

  /// Kişisel bilgileri Supabase'e günceller.
  Future<bool> updatePersonalInfo({
    required String fullName,
    required DateTime birthDate,
    required String gender,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return false;

      // "Ad Soyad" → first_name + last_name ayırma
      final parts = fullName.trim().split(RegExp(r'\s+'));
      final firstName = parts.first;
      final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

      // Cinsiyet Türkçe → DB değerine çevir (UI → DB)
      String genderDb;
      switch (gender.toLowerCase()) {
        case 'erkek':
          genderDb = 'male';
          break;
        case 'kadın':
          genderDb = 'female';
          break;
        case 'belirtmek istemiyorum':
          genderDb = 'prefer_not_to_say';
          break;
        default:
          genderDb = 'prefer_not_to_say';
      }

      await _client.from('profiles').update({
        'first_name': firstName,
        'last_name': lastName,
        'gender': genderDb,
        'date_of_birth': birthDate.toIso8601String().split('T').first,
      }).eq('id', userId);

      // Cache'i yenile
      _ref.invalidate(currentProfileProvider);

      debugPrint('✅ Kişisel bilgiler güncellendi');

      // 🏅 Profil tamamlama rozeti kontrolü (fire-and-forget)
      try { _client.rpc('award_profile_badge').then((_) {}, onError: (_) {}); } catch (_) {}

      return true;
    } catch (e) {
      debugPrint('❌ Kişisel bilgi güncelleme hatası: $e');
      return false;
    }
  }

  /// Üyeliği iptal eder ve hesabı siler.
  Future<bool> deleteMembership() async {
    try {
      // Hesap silme — Supabase Auth'tan kullanıcıyı siler
      // Not: Bu işlem Edge Function ile yapılmalı (güvenlik),
      // şimdilik sadece sign out.
      await _client.auth.signOut();
      debugPrint('✅ Üyelik iptal edildi (sign out)');
      return true;
    } catch (e) {
      debugPrint('❌ Üyelik iptal hatası: $e');
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════
// CONTROLLER (StateNotifier + Riverpod)
// ═══════════════════════════════════════════════════

class MembershipController extends StateNotifier<MembershipState> {
  final MembershipService _service;

  MembershipController(this._service)
      : super(const MembershipState(isLoading: true));

  /// Üyelik bilgilerini yükler.
  Future<void> loadDetails() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final details = await _service.getMembershipDetails();
      state = MembershipState(details: details);
    } catch (e) {
      state = const MembershipState(
        errorMessage: 'Bilgiler yüklenirken hata oluştu.',
      );
    }
  }

  /// Bildirim tercihini toggle eder.
  void toggleNotification(String type, bool value) {
    final d = state.details;
    if (d == null) return;

    switch (type) {
      case 'call':
        state = state.copyWith(details: d.copyWith(callNotifications: value));
        break;
      case 'sms':
        state = state.copyWith(details: d.copyWith(smsNotifications: value));
        break;
      case 'email':
        state = state.copyWith(details: d.copyWith(emailNotifications: value));
        break;
    }
  }

  /// İletişim bilgilerini ve bildirim tercihlerini günceller.
  /// UI'dan gelen güncel phone/email değerlerini alır.
  Future<({bool success, bool emailChanged})> updateContactInfo({
    required String phone,
    required String email,
  }) async {
    final d = state.details;
    if (d == null) return (success: false, emailChanged: false);

    try {
      final result = await _service.updateContactInfo(
        phone: phone,
        email: email,
        callNotifications: d.callNotifications,
        smsNotifications: d.smsNotifications,
        emailNotifications: d.emailNotifications,
      );
      if (result.success) {
        await loadDetails(); // State'i DB'den yeniden yükle
      }
      return result;
    } catch (_) {
      return (success: false, emailChanged: false);
    }
  }

  /// Kişisel bilgileri günceller.
  /// UI'dan gelen güncel değerleri parametre olarak alır.
  Future<bool> updatePersonalInfo({
    required String fullName,
    required DateTime birthDate,
    required String gender,
  }) async {
    if (state.details == null) return false;

    try {
      final success = await _service.updatePersonalInfo(
        fullName: fullName,
        birthDate: birthDate,
        gender: gender,
      );
      if (success) {
        await loadDetails(); // State'i DB'den yeniden yükle
      }
      return success;
    } catch (_) {
      return false;
    }
  }

  /// Üyeliği iptal eder.
  Future<bool> deleteMembership() async {
    try {
      return await _service.deleteMembership();
    } catch (_) {
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDERS
// ═══════════════════════════════════════════════════

/// Servis provider — Supabase bağlantılı.
final membershipServiceProvider = Provider<MembershipService>((ref) {
  final client = ref.read(supabaseClientProvider);
  return MembershipService(client, ref);
});

/// Controller provider — StateNotifier pattern.
final membershipControllerProvider =
    StateNotifierProvider<MembershipController, MembershipState>((ref) {
  final service = ref.read(membershipServiceProvider);
  final controller = MembershipController(service);
  controller.loadDetails();
  return controller;
});
