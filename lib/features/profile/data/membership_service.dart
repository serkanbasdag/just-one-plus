// ─────────────────────────────────────────────────────
// Just One+ — Membership Service (DB-Ready)
// Clean Architecture: UI → Controller → Service → DB
// Şimdilik mock delay ile sahte veri döner.
// Supabase entegrasyonunda sadece bu katman değişir.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
// SERVİS KATMANI — Supabase'e dönüşecek mock
// ═══════════════════════════════════════════════════

/// Üyelik verilerini sağlayan servis katmanı.
/// Supabase entegrasyonunda sadece bu sınıfın içi değişir.
class MembershipService {
  /// Sunucudan üyelik bilgilerini çeker.
  /// Mock: 800ms gecikme + statik veri döner.
  Future<MembershipDetails> getMembershipDetails() async {
    await Future.delayed(const Duration(milliseconds: 800));

    // Mock veri — Supabase'den gelecek
    return MembershipDetails(
      memberId: 'JOSC-0000001',
      fullName: 'Serkan Başdağ',
      birthDate: DateTime(1995, 3, 12),
      gender: 'Erkek',
      phone: '+90 555 123 4567',
      email: 'serkan@justone.com',
      membershipType: 'Dijital Üyelik',
      isActive: true,
      startDate: DateTime(2026, 2, 15),
      endDate: DateTime(2026, 8, 15),
      callNotifications: true,
      smsNotifications: true,
      emailNotifications: false,
    );
  }

  /// Kişisel bilgileri günceller.
  Future<bool> updatePersonalInfo({
    required String fullName,
    required DateTime birthDate,
    required String gender,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    // Mock: her zaman başarılı
    return true;
  }

  /// İletişim ve bildirim tercihlerini günceller.
  Future<bool> updateContactInfo({
    required String phone,
    required String email,
    required bool callNotifications,
    required bool smsNotifications,
    required bool emailNotifications,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return true;
  }

  /// Üyeliği iptal eder ve hesabı siler.
  Future<bool> deleteMembership() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    // Mock: başarılı silme
    return true;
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
  Future<bool> updateContactInfo() async {
    final d = state.details;
    if (d == null) return false;

    try {
      return await _service.updateContactInfo(
        phone: d.phone,
        email: d.email,
        callNotifications: d.callNotifications,
        smsNotifications: d.smsNotifications,
        emailNotifications: d.emailNotifications,
      );
    } catch (_) {
      return false;
    }
  }

  /// Kişisel bilgileri günceller.
  Future<bool> updatePersonalInfo() async {
    final d = state.details;
    if (d == null) return false;

    try {
      return await _service.updatePersonalInfo(
        fullName: d.fullName,
        birthDate: d.birthDate,
        gender: d.gender,
      );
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

/// Servis provider — tek instance.
final membershipServiceProvider = Provider<MembershipService>((ref) {
  return MembershipService();
});

/// Controller provider — StateNotifier pattern.
final membershipControllerProvider =
    StateNotifierProvider<MembershipController, MembershipState>((ref) {
  final service = ref.read(membershipServiceProvider);
  final controller = MembershipController(service);
  controller.loadDetails();
  return controller;
});
