// ─────────────────────────────────────────────────────
// Just One+ — Registration Flow Provider (Riverpod)
// 7 adımlık kayıt akışının state yönetimi.
// Her adımda toplanan veriler RegistrationData'da birikir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/registration_data.dart';
import '../../data/repositories/profile_repository.dart';
import 'auth_provider.dart';
import '../../../profile/data/profile_stats_repository.dart';

// ── Registration State ──

/// Kayıt akışının genel durumu.
enum RegistrationStatus {
  /// Veri toplama devam ediyor
  collecting,

  /// Supabase'e kayıt ediliyor
  saving,

  /// Kayıt başarıyla tamamlandı
  completed,

  /// Kayıt sırasında hata oluştu
  error,
}

/// 7 adımlık kayıt akışının state'i.
class RegistrationState {
  final int currentStep;
  final int totalSteps;
  final RegistrationData data;
  final RegistrationStatus status;
  final String? errorMessage;

  const RegistrationState({
    this.currentStep = 0,
    this.totalSteps = 7,
    this.data = const RegistrationData(),
    this.status = RegistrationStatus.collecting,
    this.errorMessage,
  });

  /// İlerleme oranı (0.0 — 1.0).
  double get progress => (currentStep + 1) / totalSteps;

  RegistrationState copyWith({
    int? currentStep,
    RegistrationData? data,
    RegistrationStatus? status,
    String? errorMessage,
  }) {
    return RegistrationState(
      currentStep: currentStep ?? this.currentStep,
      totalSteps: totalSteps,
      data: data ?? this.data,
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }
}

// ── Registration Controller ──

/// 7 adımlık kayıt akışını yöneten StateNotifier.
///
/// Her adımda ilgili veri güncellenir.
/// Son adımda tüm veriler Supabase'e kaydedilir.
class RegistrationController extends StateNotifier<RegistrationState> {
  final ProfileRepository _profileRepo;
  final AuthController _authController;
  final Ref _ref;

  RegistrationController(this._profileRepo, this._authController, this._ref)
      : super(const RegistrationState());

  // ── Adım Navigasyonu ──

  /// Sonraki adıma geç.
  void nextStep() {
    if (state.currentStep < state.totalSteps - 1) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    }
  }

  /// Önceki adıma dön.
  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  /// Belirli bir adıma git (OTP sonrası jump için).
  void goToStep(int step) {
    if (step >= 0 && step < state.totalSteps) {
      state = state.copyWith(currentStep: step);
    }
  }

  // ── Veri Güncelleme (Adım Adım) ──

  /// Adım 1: Email & Şifre
  void updateEmailPassword(String email, String password) {
    state = state.copyWith(
      data: state.data.copyWith(email: email, password: password),
    );
  }

  /// Adım 2: İsim & Doğum Tarihi
  void updateNameBirthday({
    required String firstName,
    required String lastName,
    required DateTime dateOfBirth,
  }) {
    state = state.copyWith(
      data: state.data.copyWith(
        firstName: firstName,
        lastName: lastName,
        dateOfBirth: dateOfBirth,
      ),
    );
  }

  /// Adım 3: Cinsiyet, Boy & Kilo + Birim Tercihi
  void updateBodyMetrics({
    required String gender,
    required double heightCm,
    required double weightKg,
    String weightUnit = 'kg',
    String distanceUnit = 'km',
  }) {
    state = state.copyWith(
      data: state.data.copyWith(
        gender: gender,
        heightCm: heightCm,
        weightKg: weightKg,
        weightUnit: weightUnit,
        distanceUnit: distanceUnit,
      ),
    );
  }

  /// Adım 4: Fitness Seviyesi
  void updateFitnessLevel(String level) {
    state = state.copyWith(
      data: state.data.copyWith(fitnessLevel: level),
    );
  }

  /// Adım 5: Ana Hedef (çoklu seçim)
  void updateGoal(List<String> goals) {
    state = state.copyWith(
      data: state.data.copyWith(primaryGoal: goals),
    );
  }

  /// Adım 6: Haftalık Müsaitlik
  void updateAvailability(int daysPerWeek) {
    state = state.copyWith(
      data: state.data.copyWith(daysPerWeek: daysPerWeek),
    );
  }

  /// Adım 7: Ekipman (çoklu seçim)
  void updateEquipment(List<String> equipment) {
    state = state.copyWith(
      data: state.data.copyWith(equipment: equipment),
    );
  }

  // ── Veri Kaydetme (Supabase) ──

  /// Tüm toplanan verileri Supabase'e atomik olarak kaydeder.
  ///
  /// Trigger kaldırıldığı için profil satırı henüz yok.
  /// Bu metot profiles + user_stats'ı tek seferde INSERT eder.
  /// SADECE 7. adım tamamlandığında çağrılır.
  Future<void> saveAllData() async {
    state = state.copyWith(status: RegistrationStatus.saving);

    try {
      final userId = _authController.state.userId;
      if (userId == null) {
        throw Exception('Kullanıcı oturumu bulunamadı.');
      }

      // Atomik: profiles + user_stats tek seferde oluştur
      await _profileRepo.completeOnboarding(
        userId: userId,
        data: state.data,
      );

      // Auth state'i güncelle — onboarding tamamlandı
      _authController.markOnboardingCompleted();

      // Profil verisini yeniden fetch et — "Kullanıcı" fallback'ini önle
      _ref.invalidate(currentProfileProvider);

      state = state.copyWith(status: RegistrationStatus.completed);
      debugPrint('🎉 Kayıt akışı tamamlandı!');

      // 🏅 Profil tamamlama rozeti kontrolü (fire-and-forget)
      try { Supabase.instance.client.rpc('award_profile_badge').then((_) {}, onError: (_) {}); } catch (_) {}
    } catch (e) {
      debugPrint('❌ Kayıt kaydetme hatası: $e');
      state = state.copyWith(
        status: RegistrationStatus.error,
        errorMessage: 'Veriler kaydedilemedi. Lütfen tekrar dene.',
      );
    }
  }

  /// State'i sıfırla (yeni kayıt akışı için).
  void reset() {
    state = const RegistrationState();
  }
}

// ── Provider Tanımı ──

/// Registration controller provider.
final registrationControllerProvider =
    StateNotifierProvider<RegistrationController, RegistrationState>((ref) {
  final profileRepo = ref.watch(profileRepositoryProvider);
  final authController = ref.watch(authControllerProvider.notifier);
  return RegistrationController(profileRepo, authController, ref);
});
