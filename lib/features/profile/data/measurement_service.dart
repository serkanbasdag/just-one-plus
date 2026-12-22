// ─────────────────────────────────────────────────────
// Just One+ — Measurement Service
// Supabase user_measurements tablosu üzerinden
// ölçüm CRUD işlemleri + trend hesaplamaları.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math' show log, ln10;

import '../../../core/utils/unit_converter.dart';
import '../../../core/network/supabase_client_provider.dart';
import '../../league/data/repositories/league_repository.dart';

/// Ölçüm verilerini Supabase üzerinden yönetir.
/// Tüm CRUD operasyonları `user_measurements` tablosuna yönelir.
class MeasurementService {
  final SupabaseClient _client;
  final LeagueRepository _leagueRepo;

  MeasurementService(this._client, this._leagueRepo);

  // ── Kaydetme ──

  /// Yeni ölçüm kaydı oluşturur.
  ///
  /// Aynı zamanda `user_stats` tablosundaki boy/kilo değerlerini
  /// son ölçüm olarak günceller (en güncel snapshot).
  ///
  /// [data] anahtarları: boy, kilo, boyun, bel, kalca,
  /// gogus, omuz, sagKol, solKol, sagBilek, solBilek,
  /// sagUstBacak, solUstBacak, sagKalf, solKalf
  Future<bool> saveMeasurements(Map<String, dynamic> data) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return false;

      final payload = {
        'user_id': user.id,
        'height_cm': _parseDouble(data['boy']),
        'weight_kg': _parseDouble(data['kilo']),
        'neck_cm': _parseDouble(data['boyun']),
        'chest_cm': _parseDouble(data['gogus']),
        'shoulder_cm': _parseDouble(data['omuz']),
        'waist_cm': _parseDouble(data['bel']),
        'hip_cm': _parseDouble(data['kalca']),
        'right_arm_cm': _parseDouble(data['sagKol']),
        'left_arm_cm': _parseDouble(data['solKol']),
        'right_wrist_cm': _parseDouble(data['sagBilek']),
        'left_wrist_cm': _parseDouble(data['solBilek']),
        'right_thigh_cm': _parseDouble(data['sagUstBacak']),
        'left_thigh_cm': _parseDouble(data['solUstBacak']),
        'right_calf_cm': _parseDouble(data['sagKalf']),
        'left_calf_cm': _parseDouble(data['solKalf']),
      };

      // Null değerleri temizle (boş bırakılan alanlar)
      payload.removeWhere((_, v) => v == null);

      await _client.from('user_measurements').insert(payload);
      debugPrint('✅ Measurement saved');

      // user_stats güncelle (son ölçüm olarak)
      final heightCm = _parseDouble(data['boy']);
      final weightKg = _parseDouble(data['kilo']);
      if (heightCm != null || weightKg != null) {
        final statsUpdate = <String, dynamic>{};
        if (heightCm != null) statsUpdate['height_cm'] = heightCm;
        if (weightKg != null) statsUpdate['weight_kg'] = weightKg;
        await _client
            .from('user_stats')
            .update(statsUpdate)
            .eq('user_id', user.id);
        debugPrint('✅ User stats synced with latest measurement');
      }

      return true;
    } catch (e) {
      debugPrint('❌ Measurement save error: $e');
      return false;
    }
  }

  // ── Geçmiş Sorgulama ──

  /// Kullanıcının tüm ölçüm geçmişini tarih sırasına göre getirir.
  Future<List<MeasurementRecord>> getMeasurementHistory() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return [];

      // Profil bilgilerini çek (yaş, cinsiyet için)
      final profile = await _client
          .from('profiles')
          .select('date_of_birth, gender')
          .eq('id', user.id)
          .maybeSingle();

      final gender = profile?['gender'] as String? ?? 'male';
      int age = 25; // fallback
      if (profile?['date_of_birth'] != null) {
        final dob = DateTime.tryParse(profile!['date_of_birth'] as String);
        if (dob != null) {
          age = DateTime.now().difference(dob).inDays ~/ 365;
        }
      }

      final response = await _client
          .from('user_measurements')
          .select()
          .eq('user_id', user.id)
          .order('measured_at', ascending: false);

      return (response as List).map((json) {
        final map = json as Map<String, dynamic>;
        return MeasurementRecord(
          id: map['id'] as String,
          date: DateTime.parse(map['measured_at'] as String).toUtc(),
          weight: (map['weight_kg'] as num).toDouble(),
          height: (map['height_cm'] as num?)?.toDouble() ?? 170,
          age: age,
          gender: gender,
          neckCm: (map['neck_cm'] as num?)?.toDouble(),
          chestCm: (map['chest_cm'] as num?)?.toDouble(),
          shoulderCm: (map['shoulder_cm'] as num?)?.toDouble(),
          waistCm: (map['waist_cm'] as num?)?.toDouble(),
          hipCm: (map['hip_cm'] as num?)?.toDouble(),
          rightArmCm: (map['right_arm_cm'] as num?)?.toDouble(),
          leftArmCm: (map['left_arm_cm'] as num?)?.toDouble(),
          rightWristCm: (map['right_wrist_cm'] as num?)?.toDouble(),
          leftWristCm: (map['left_wrist_cm'] as num?)?.toDouble(),
          rightThighCm: (map['right_thigh_cm'] as num?)?.toDouble(),
          leftThighCm: (map['left_thigh_cm'] as num?)?.toDouble(),
          rightCalfCm: (map['right_calf_cm'] as num?)?.toDouble(),
          leftCalfCm: (map['left_calf_cm'] as num?)?.toDouble(),
        );
      }).toList();
    } catch (e) {
      debugPrint('❌ Measurement history fetch error: $e');
      return [];
    }
  }

  /// Son ölçüm kaydını getirir.
  Future<Map<String, dynamic>?> getLatestMeasurements() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      final response = await _client
          .from('user_measurements')
          .select()
          .eq('user_id', user.id)
          .order('measured_at', ascending: false)
          .limit(1)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('❌ Latest measurement fetch error: $e');
      return null;
    }
  }

  // ── Silme ──

  /// Belirtilen ölçüm kaydını siler.
  /// Efor puanını storno ettikten sonra fiziksel silme yapar.
  Future<bool> deleteMeasurement(String measurementId) async {
    try {
      // ── Efor puanını storno et (silme öncesi) ──
      try {
        await _leagueRepo.rollbackEffortLog(
          sourceId: measurementId,
          sourceType: 'measurement',
        );
      } on RollbackException catch (e) {
        if (e.code != 'ALREADY_ROLLED_BACK' && e.code != 'LOG_NOT_FOUND') rethrow;
        debugPrint('⚠️ Measurement rollback skipped: ${e.code}');
      }

      await _client
          .from('user_measurements')
          .delete()
          .eq('id', measurementId);
      debugPrint('✅ Measurement deleted: $measurementId');
      return true;
    } catch (e) {
      debugPrint('❌ Measurement delete error: $e');
      return false;
    }
  }

  // ── Helper ──

  /// String'den double parse eder. Boş veya geçersiz → null.
  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      if (value.trim().isEmpty) return null;
      return double.tryParse(value.replaceAll(',', '.'));
    }
    return null;
  }
}

// ═══════════════════════════════════════════════════
// MEASUREMENT RECORD MODEL
// ═══════════════════════════════════════════════════

/// Tek bir ölçüm kaydını temsil eder.
/// BMI ve BMR değerleri, kilo/boy/yaş/cinsiyet üzerinden dinamik hesaplanır.
class MeasurementRecord {
  final String id;
  final DateTime date;
  final UnitSystem unitSystem;
  final double weight;
  final double height; // cm
  final int age;
  final String gender; // 'male' veya 'female'

  // Detaylı ölçümler (nullable)
  final double? neckCm;
  final double? chestCm;
  final double? shoulderCm;
  final double? waistCm;
  final double? hipCm;
  final double? rightArmCm;
  final double? leftArmCm;
  final double? rightWristCm;
  final double? leftWristCm;
  final double? rightThighCm;
  final double? leftThighCm;
  final double? rightCalfCm;
  final double? leftCalfCm;

  const MeasurementRecord({
    required this.id,
    required this.date,
    required this.weight,
    required this.height,
    this.unitSystem = UnitSystem.metric,
    this.age = 25,
    this.gender = 'male',
    this.neckCm,
    this.chestCm,
    this.shoulderCm,
    this.waistCm,
    this.hipCm,
    this.rightArmCm,
    this.leftArmCm,
    this.rightWristCm,
    this.leftWristCm,
    this.rightThighCm,
    this.leftThighCm,
    this.rightCalfCm,
    this.leftCalfCm,
  });

  /// BMI = kilo / (boy_metre)^2
  double get bmi => calculateBMI(
    UnitConverter.ensureKg(weight, unitSystem),
    UnitConverter.ensureCm(height, unitSystem),
  );

  /// BMR (Mifflin–St Jeor)
  int get bmr => calculateBMR(
    UnitConverter.ensureKg(weight, unitSystem),
    UnitConverter.ensureCm(height, unitSystem),
    age,
    gender,
  );

  /// Formatlı tarih string (DD.MM.YYYY - HH:mm) — yerel saat
  String get formattedDate {
    final d = date.toLocal();
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year} - '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  /// Formatlı kısa tarih (DD.MM.YYYY) — yerel saat
  String get shortDate {
    final d = date.toLocal();
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year}';
  }

  /// Navy Method Body Fat % tahmini.
  /// Erkek: 86.010×log10(bel-boyun) – 70.041×log10(boy) + 36.76
  /// Kadın: 163.205×log10(bel+kalça-boyun) – 97.684×log10(boy) – 78.387
  /// Ref: Hodgdon & Beckett (1984)
  double? get estimatedBodyFat {
    if (waistCm == null || neckCm == null) return null;
    if (gender == 'female' && hipCm == null) return null;

    // Imperial guard — tüm ölçümleri metriğe normalize et
    final h = UnitConverter.ensureCm(height, unitSystem);
    final waist = UnitConverter.ensureCm(waistCm!, unitSystem);
    final neck = UnitConverter.ensureCm(neckCm!, unitSystem);
    final hip = hipCm != null ? UnitConverter.ensureCm(hipCm!, unitSystem) : null;

    if (h <= 0 || waist <= neck) return null;

    if (gender == 'female') {
      final combo = waist + hip! - neck;
      if (combo <= 0) return null;
      final val = 163.205 * _log10(combo)
                - 97.684 * _log10(h)
                - 78.387;
      if (val.isNaN || val.isInfinite) return null;
      return double.parse(val.clamp(3.0, 60.0).toStringAsFixed(1));
    } else {
      final diff = waist - neck;
      if (diff <= 0) return null;
      final val = 86.010 * _log10(diff)
                - 70.041 * _log10(h)
                + 36.76;
      if (val.isNaN || val.isInfinite) return null;
      return double.parse(val.clamp(3.0, 60.0).toStringAsFixed(1));
    }
  }

  /// Bel/Kalça oranı (Waist-to-Hip Ratio).
  /// WHO sağlık risk göstergesi.
  double? get whr {
    if (waistCm == null || hipCm == null || hipCm! <= 0) return null;
    final waist = UnitConverter.ensureCm(waistCm!, unitSystem);
    final hip = UnitConverter.ensureCm(hipCm!, unitSystem);
    if (hip <= 0) return null;
    return double.parse((waist / hip).toStringAsFixed(2));
  }

  /// WHR risk kategorisi.
  String? get whrRiskCategory {
    final ratio = whr;
    if (ratio == null) return null;
    if (gender == 'female') {
      if (ratio < 0.80) return 'Düşük Risk';
      if (ratio < 0.85) return 'Orta Risk';
      return 'Yüksek Risk';
    } else {
      if (ratio < 0.90) return 'Düşük Risk';
      if (ratio < 1.00) return 'Orta Risk';
      return 'Yüksek Risk';
    }
  }

  /// Yağsız Vücut Kütlesi (Lean Body Mass).
  /// LBM = Weight × (1 - BodyFat% / 100)
  double? get leanBodyMass {
    final bf = estimatedBodyFat;
    if (bf == null) return null;
    final val = weight * (1 - bf / 100);
    if (val.isNaN || val.isInfinite) return null;
    return double.parse(val.toStringAsFixed(1));
  }

  /// log10 helper.
  static double _log10(double x) => log(x) / ln10;
}

// ═══════════════════════════════════════════════════
// PURE HESAPLAMA FONKSİYONLARI
// ═══════════════════════════════════════════════════

/// BMI (Body Mass Index) hesaplar.
/// Formül: kilo(kg) / (boy(m))^2
/// Örn: 85 kg, 177 cm → 85 / (1.77)^2 = 27.1
double calculateBMI(double weightKg, double heightCm) {
  if (heightCm <= 0 || weightKg <= 0) return 0;
  final heightM = heightCm / 100;
  final result = weightKg / (heightM * heightM);
  if (!result.isFinite) return 0;
  return double.parse(result.toStringAsFixed(1));
}

/// BMR (Basal Metabolic Rate) hesaplar — Mifflin–St Jeor denklemi.
/// Erkek: 10 × kilo + 6.25 × boy(cm) – 5 × yaş + 5
/// Kadın: 10 × kilo + 6.25 × boy(cm) – 5 × yaş – 161
int calculateBMR(double weightKg, double heightCm, int age, String gender) {
  if (weightKg <= 0 || heightCm <= 0 || age <= 0) return 0;
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  final offset = gender == 'female' ? -161 : 5;
  final result = (base + offset).round();
  return result.isFinite ? result : 0;
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — SupabaseClient + LeagueRepository inject edilir.
final measurementServiceProvider = Provider<MeasurementService>((ref) {
  final client = ref.read(supabaseClientProvider);
  final leagueRepo = ref.read(leagueRepositoryProvider);
  return MeasurementService(client, leagueRepo);
});
