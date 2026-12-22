// ─────────────────────────────────────────────────────
// Just One+ — Registration Data Model
// 7 adımlık kayıt akışındaki tüm toplanan verileri
// tek bir immutable modelde taşır.
// ─────────────────────────────────────────────────────

/// Kayıt akışı boyunca adım adım toplanan verileri
/// tutan immutable veri sınıfı.
///
/// Her adımda ilgili alan güncellenir ve akışın sonunda
/// [profiles] + [user_stats] tablolarına kaydedilir.
class RegistrationData {
  // ── Adım 1: Kimlik (Auth) ──
  final String? email;
  final String? password;

  // ── Adım 2: Kişisel Bilgiler ──
  final String? firstName;
  final String? lastName;
  final DateTime? dateOfBirth;

  // ── Adım 3: Fiziksel Veriler ──
  final String? gender; // 'male', 'female', 'prefer_not_to_say'
  final double? heightCm;
  final double? weightKg;

  // ── Adım 4: Fitness Seviyesi ──
  final String? fitnessLevel; // 'beginner', 'intermediate', 'advanced', 'elite'

  // ── Adım 5: Hedef ──
  final List<String>? primaryGoal; // 'weight_loss', 'muscle_gain', 'strength_performance', 'general_fitness' (multi-select)

  // ── Adım 6: Müsaitlik ──
  final int? daysPerWeek; // 1-7

  // ── Adım 7: Ekipman ──
  final List<String>? equipment; // 'gym', 'home', 'outdoor' (multi-select)

  // ── Birim Tercihleri ──
  final String weightUnit;  // 'kg' veya 'lbs'
  final String distanceUnit; // 'km' veya 'mi'

  const RegistrationData({
    this.email,
    this.password,
    this.firstName,
    this.lastName,
    this.dateOfBirth,
    this.gender,
    this.heightCm,
    this.weightKg,
    this.fitnessLevel,
    this.primaryGoal,
    this.daysPerWeek,
    this.equipment,
    this.weightUnit = 'kg',
    this.distanceUnit = 'km',
  });

  /// Belirli alanları güncelleyerek yeni bir kopya oluşturur.
  RegistrationData copyWith({
    String? email,
    String? password,
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    String? gender,
    double? heightCm,
    double? weightKg,
    String? fitnessLevel,
    List<String>? primaryGoal,
    int? daysPerWeek,
    List<String>? equipment,
    String? weightUnit,
    String? distanceUnit,
  }) {
    return RegistrationData(
      email: email ?? this.email,
      password: password ?? this.password,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      fitnessLevel: fitnessLevel ?? this.fitnessLevel,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      equipment: equipment ?? this.equipment,
      weightUnit: weightUnit ?? this.weightUnit,
      distanceUnit: distanceUnit ?? this.distanceUnit,
    );
  }

  /// Profil tablosuna yazılacak JSON çıktısı.
  Map<String, dynamic> toProfileJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'date_of_birth': dateOfBirth?.toIso8601String().split('T').first,
      'gender': gender,
      'onboarding_completed': true,
      'weight_unit': weightUnit,
      'distance_unit': distanceUnit,
      // Lig sistemi — gözlem periyodunu başlat
      'league_status': 'placement',
      'placement_start_date': DateTime.now().toIso8601String().split('T').first,
    };
  }

  /// User stats tablosuna yazılacak JSON çıktısı.
  /// NOT: height_cm ve weight_kg burada değil, user_measurements'ta.
  Map<String, dynamic> toUserStatsJson(String userId) {
    return {
      'user_id': userId,
      'height_cm': heightCm ?? 170.0,
      'weight_kg': weightKg ?? 70.0,
      'fitness_level': fitnessLevel ?? 'beginner',
      'primary_goal': primaryGoal ?? const ['general_fitness'],
      'days_per_week': daysPerWeek ?? 3,
      'equipment': equipment ?? const ['gym'],
    };
  }

  /// İlk ölçüm kaydı — user_measurements tablosuna INSERT.
  /// Onboarding sırasında toplanan boy/kilo verileri
  /// tarihsel ölçüm olarak bu tabloya yazılır.
  Map<String, dynamic> toInitialMeasurementJson(String userId) {
    return {
      'user_id': userId,
      'height_cm': heightCm ?? 170.0,
      'weight_kg': weightKg ?? 70.0,
    };
  }
}
