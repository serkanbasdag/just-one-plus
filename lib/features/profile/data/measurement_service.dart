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
      return [
        MeasurementRecord(
          date: DateTime(2026, 4, 18, 0, 58),
          weight: 88.0,
          height: 177,
          bmi: 28.1,
          bmr: 1851,
        ),
        MeasurementRecord(
          date: DateTime(2026, 3, 18, 14, 30),
          weight: 80.0,
          height: 177,
          bmi: 25.5,
          bmr: 1771,
        ),
        MeasurementRecord(
          date: DateTime(2026, 2, 10, 9, 0),
          weight: 83.5,
          height: 177,
          bmi: 26.7,
          bmr: 1806,
        ),
        MeasurementRecord(
          date: DateTime(2026, 1, 5, 11, 15),
          weight: 85.0,
          height: 177,
          bmi: 27.1,
          bmr: 1821,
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
class MeasurementRecord {
  final DateTime date;
  final double weight;
  final double height; // cm
  final double bmi;
  final int bmr;

  const MeasurementRecord({
    required this.date,
    required this.weight,
    required this.height,
    required this.bmi,
    required this.bmr,
  });

  /// Formatlı tarih string (DD.MM.YYYY - HH:mm)
  String get formattedDate {
    final d = date;
    return '${d.day.toString().padLeft(2, '0')}.'
        '${d.month.toString().padLeft(2, '0')}.'
        '${d.year} - '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — tek instance.
final measurementServiceProvider = Provider<MeasurementService>((ref) {
  return MeasurementService();
});
