// ─────────────────────────────────────────────────────
// Just One+ — Measurement Service
// DB-Ready: Şimdilik mock, ileride Supabase entegrasyonu.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ölçüm verilerini yönetecek servis katmanı.
/// İleride Supabase SDK çağrılarına dönüştürülecek.
class MeasurementService {
  /// Ölçüm verilerini veritabanına kaydeder.
  ///
  /// [data] anahtarları: boy, kilo, boyun, bel, kalca,
  /// gogus, omuz, sagKol, solKol, sagBilek, solBilek,
  /// sagUstBacak, solUstBacak, sagKalf, solKalf
  ///
  /// Başarılı ise `true`, hata durumunda `false` döner.
  Future<bool> saveMeasurements(Map<String, dynamic> data) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // await supabase.from('measurements').insert(data);
      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcının son ölçümlerini getirir.
  ///
  /// İleride Supabase'den çekilecek.
  Future<Map<String, dynamic>?> getLatestMeasurements() async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // final response = await supabase
      //     .from('measurements')
      //     .select()
      //     .eq('user_id', userId)
      //     .order('created_at', ascending: false)
      //     .limit(1)
      //     .maybeSingle();
      await Future.delayed(const Duration(milliseconds: 500));
      return null; // Henüz kayıt yok
    } catch (_) {
      return null;
    }
  }

  /// Geçmiş ölçüm kayıtlarını getirir.
  ///
  /// İleride Supabase'den çekilecek.
  Future<List<MeasurementRecord>> getMeasurementHistory() async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // final response = await supabase
      //     .from('measurements')
      //     .select()
      //     .eq('user_id', userId)
      //     .order('created_at', ascending: false);
      await Future.delayed(const Duration(milliseconds: 500));

      // Mock: Yaş 28 (Erkek) — ileride kullanıcı profilinden alınacak
      const mockAge = 28;
      const mockGender = 'male';

      return [
        MeasurementRecord(
          date: DateTime(2026, 4, 18, 0, 58),
          weight: 88.0,
          height: 177,
          age: mockAge,
          gender: mockGender,
        ),
        MeasurementRecord(
          date: DateTime(2026, 3, 18, 14, 30),
          weight: 80.0,
          height: 177,
          age: mockAge,
          gender: mockGender,
        ),
        MeasurementRecord(
          date: DateTime(2026, 2, 10, 9, 0),
          weight: 83.5,
          height: 177,
          age: mockAge,
          gender: mockGender,
        ),
        MeasurementRecord(
          date: DateTime(2026, 1, 5, 11, 15),
          weight: 85.0,
          height: 177,
          age: mockAge,
          gender: mockGender,
        ),
      ];
    } catch (_) {
      return [];
    }
  }

  /// Belirtilen ölçüm kaydını siler.
  ///
  /// [measurementId] silinecek kaydın ID'si.
  /// İleride Supabase'den silinecek.
  Future<bool> deleteMeasurement(String measurementId) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // await supabase
      //     .from('measurements')
      //     .delete()
      //     .eq('id', measurementId);
      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Hukuki metni (Aydınlatma / Açık Rıza) veritabanından çeker.
  ///
  /// [documentType] 'aydinlatma' veya 'riza' olabilir.
  /// İleride Supabase'den çekilecek.
  Future<String> fetchLegalText(String documentType) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // final response = await supabase
      //     .from('legal_documents')
      //     .select('content')
      //     .eq('type', documentType)
      //     .single();
      // return response['content'] as String;
      await Future.delayed(const Duration(seconds: 1));

      if (documentType == 'aydinlatma') {
        return '''
AYDINLATMA METNİ

Just One Plus Spor ve Sağlık Hizmetleri A.Ş. ("Şirket") olarak kişisel verilerinizin korunmasına büyük önem veriyoruz.

6698 sayılı Kişisel Verilerin Korunması Kanunu ("KVKK") kapsamında, vücut ölçüm verileriniz (boy, kilo, çevre ölçüleri vb.) özel nitelikli kişisel veri olarak işlenmektedir.

1. Veri Sorumlusu
Just One Plus Spor ve Sağlık Hizmetleri A.Ş.

2. İşlenen Kişisel Veriler
• Boy, kilo, vücut çevresi ölçümleri
• Ölçüm tarihi ve saati
• Kullanıcı kimlik bilgisi

3. İşleme Amaçları
• Fitness gelişiminizin takibi
• Kişiselleştirilmiş antrenman önerileri
• İstatistiksel raporlama

4. Veri Saklama Süresi
Üyeliğiniz devam ettiği sürece saklanır. Üyelik iptali halinde 6 ay içinde silinir.

5. Haklarınız
KVKK'nın 11. maddesi kapsamında; verilerinize erişim, düzeltme, silme ve itiraz haklarınız bulunmaktadır.
''';
      } else {
        return '''
AÇIK RIZA METNİ

Just One Plus Spor ve Sağlık Hizmetleri A.Ş. tarafından hazırlanan Aydınlatma Metni'ni okudum ve anladım.

Bu kapsamda;

• Vücut ölçüm verilerimin (boy, kilo, boyun çevresi, bel çevresi, kalça çevresi, göğüs, omuz, kol, bilek, bacak ve kalf ölçülerinin) toplanmasına, işlenmesine ve saklanmasına,

• Bu verilerin fitness gelişimimin takibi, kişiselleştirilmiş antrenman önerileri sunulması ve istatistiksel raporlama amacıyla kullanılmasına,

• Verilerimin Just One Plus platformu içerisinde güvenli sunucularda saklanmasına,

özgür iradem ile açık rıza veriyorum.

Bu rızamı her zaman geri çekme hakkım saklıdır.
''';
      }
    } catch (_) {
      return 'Metin yüklenirken bir hata oluştu.';
    }
  }
}

// ═══════════════════════════════════════════════════
// MEASUREMENT RECORD MODEL
// ═══════════════════════════════════════════════════

/// Tek bir ölçüm kaydını temsil eder.
/// BMI ve BMR değerleri, kilo/boy/yaş/cinsiyet üzerinden dinamik hesaplanır.
class MeasurementRecord {
  final DateTime date;
  final double weight;
  final double height; // cm
  final int age;
  final String gender; // 'male' veya 'female'

  const MeasurementRecord({
    required this.date,
    required this.weight,
    required this.height,
    this.age = 25,
    this.gender = 'male',
  });

  /// BMI = kilo / (boy_metre)^2
  double get bmi => calculateBMI(weight, height);

  /// BMR (Mifflin–St Jeor)
  int get bmr => calculateBMR(weight, height, age, gender);

  /// Formatlı tarih string (DD.MM.YYYY - HH:mm)
  String get formattedDate {
    final d = date;
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year} - '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  /// Formatlı kısa tarih (DD.MM.YYYY)
  String get shortDate {
    final d = date;
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year}';
  }
}

// ═══════════════════════════════════════════════════
// PURE HESAPLAMA FONKSİYONLARI
// ═══════════════════════════════════════════════════

/// BMI (Body Mass Index) hesaplar.
/// Formül: kilo(kg) / (boy(m))^2
/// Örn: 85 kg, 177 cm → 85 / (1.77)^2 = 27.1
double calculateBMI(double weightKg, double heightCm) {
  if (heightCm <= 0) return 0;
  final heightM = heightCm / 100;
  final result = weightKg / (heightM * heightM);
  return double.parse(result.toStringAsFixed(1));
}

/// BMR (Basal Metabolic Rate) hesaplar — Mifflin–St Jeor denklemi.
/// Erkek: 10 × kilo + 6.25 × boy(cm) – 5 × yaş + 5
/// Kadın: 10 × kilo + 6.25 × boy(cm) – 5 × yaş – 161
int calculateBMR(double weightKg, double heightCm, int age, String gender) {
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  final offset = gender == 'female' ? -161 : 5;
  return (base + offset).round();
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — tek instance.
final measurementServiceProvider = Provider<MeasurementService>((ref) {
  return MeasurementService();
});
