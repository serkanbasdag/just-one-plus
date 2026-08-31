// ─────────────────────────────────────────────────────
// Just One+ — Unit Converter
// Metrik ↔ Imperial birim dönüşüm fonksiyonları.
// Tüm formüller (BMI, BMR, Navy BF%) metrik alır.
// Imperial veri gelirse önce dönüştürülür.
// ─────────────────────────────────────────────────────

/// Birim sistemi.
enum UnitSystem { metric, imperial }

/// Tüm birim dönüşüm fonksiyonları — pure, stateless.
abstract final class UnitConverter {
  // ── Ağırlık ──
  static double lbsToKg(double lbs) => lbs * 0.453592;
  static double kgToLbs(double kg) => kg * 2.20462;

  // ── Uzunluk ──
  static double inchToCm(double inch) => inch * 2.54;
  static double cmToInch(double cm) => cm / 2.54;

  // ── Feet+Inch → cm ──
  static double feetInchToCm(int feet, double inch) =>
      (feet * 12 + inch) * 2.54;

  static (int feet, double inch) cmToFeetInch(double cm) {
    final totalInch = cm / 2.54;
    final feet = totalInch ~/ 12;
    final remainingInch = totalInch % 12;
    return (feet, double.parse(remainingInch.toStringAsFixed(1)));
  }

  // ── Mesafe (Distance) ──
  static double kmToMiles(double km) => km * 0.621371;
  static double milesToKm(double miles) => miles * 1.60934;
  static double metersToMiles(double meters) => meters / 1609.34;
  static double milesToMeters(double miles) => miles * 1609.34;
  static double metersToKm(double meters) => meters / 1000.0;

  // ── Güvenli dönüşüm guard'ları (UnitSystem enum) ──
  /// Gelen veriyi metrik sisteme normalize eder.
  static double ensureKg(double value, UnitSystem system) =>
      system == UnitSystem.imperial ? lbsToKg(value) : value;

  static double ensureCm(double value, UnitSystem system) =>
      system == UnitSystem.imperial ? inchToCm(value) : value;

  static double ensureMeters(double value, UnitSystem system) =>
      system == UnitSystem.imperial ? milesToMeters(value) : value;

  // ── Güvenli dönüşüm guard'ları (String tabanlı — provider ile uyumlu) ──
  static double ensureKgStr(double value, String weightUnit) =>
      weightUnit == 'lbs' ? lbsToKg(value) : value;

  static double ensureCmStr(double value, String weightUnit) =>
      weightUnit == 'lbs' ? inchToCm(value) : value;

  static double ensureMetersStr(double value, String distanceUnit) =>
      distanceUnit == 'mi' ? milesToMeters(value) : value;

  // ── Metrik → Gösterim birimi (DB'den okuma) ──
  static double kgToDisplay(double kg, String weightUnit) =>
      weightUnit == 'lbs' ? kgToLbs(kg) : kg;

  static double cmToDisplay(double cm, String weightUnit) =>
      weightUnit == 'lbs' ? cmToInch(cm) : cm;

  static double metersToDisplay(double meters, String distanceUnit) =>
      distanceUnit == 'mi' ? metersToMiles(meters) : metersToKm(meters);

  // ── Gösterim formatlama (UnitSystem enum) ──
  static String formatWeight(double kg, UnitSystem system) =>
      system == UnitSystem.imperial
          ? '${kgToLbs(kg).toStringAsFixed(1)} lbs'
          : '${kg.toStringAsFixed(1)} kg';

  static String formatLength(double cm, UnitSystem system) =>
      system == UnitSystem.imperial
          ? '${cmToInch(cm).toStringAsFixed(1)} inç'
          : '${cm.toStringAsFixed(1)} cm';

  static String formatHeight(double cm, UnitSystem system) {
    if (system == UnitSystem.imperial) {
      final (feet, inch) = cmToFeetInch(cm);
      return '$feet\'${inch.toStringAsFixed(0)}"';
    }
    return '${cm.toStringAsFixed(0)} cm';
  }

  // ── Gösterim formatlama (String tabanlı — provider ile uyumlu) ──
  static String formatWeightStr(double kg, String weightUnit) =>
      weightUnit == 'lbs'
          ? '${kgToLbs(kg).toStringAsFixed(1)} lbs'
          : '${kg.toStringAsFixed(1)} kg';

  static String formatWeightCompact(double kg, String weightUnit) =>
      weightUnit == 'lbs'
          ? kgToLbs(kg).toStringAsFixed(1)
          : kg.toStringAsFixed(1);

  static String formatLengthStr(double cm, String weightUnit) =>
      weightUnit == 'lbs'
          ? '${cmToInch(cm).toStringAsFixed(1)} inç'
          : '${cm.toStringAsFixed(1)} cm';

  /// Volüm formatlama — büyük sayılar kısaltılır.
  /// Metrik: kg / t (ton), Imperial: lbs / klbs (kilo-pound).
  static String formatVolume(double kg, String weightUnit) {
    if (weightUnit == 'lbs') {
      final lbs = kgToLbs(kg);
      if (lbs >= 1000) return '${(lbs / 1000).toStringAsFixed(1)}k lbs';
      return '${lbs.toStringAsFixed(0)} lbs';
    }
    if (kg >= 1000) return '${(kg / 1000).toStringAsFixed(1)}t';
    return '${kg.toStringAsFixed(0)} kg';
  }

  /// Mesafe formatlama — metre cinsinden gelen değeri gösterir.
  static String formatDistance(double meters, String distanceUnit) =>
      distanceUnit == 'mi'
          ? '${metersToMiles(meters).toStringAsFixed(1)} mil'
          : '${metersToKm(meters).toStringAsFixed(1)} km';

  // ── Birim etiketleri ──
  static String weightLabel(String weightUnit) =>
      weightUnit == 'lbs' ? 'lbs' : 'kg';

  static String distanceLabel(String distanceUnit) =>
      distanceUnit == 'mi' ? 'mil' : 'km';

  static String lengthLabel(String weightUnit) =>
      weightUnit == 'lbs' ? 'inç' : 'cm';

  // ── Stepper sabitleri ──
  static double weightStep(String weightUnit) =>
      weightUnit == 'lbs' ? 5.0 : 2.5;

  static double weightMin(String weightUnit) =>
      weightUnit == 'lbs' ? 5.0 : 2.5;

  static double weightMax(String weightUnit) =>
      weightUnit == 'lbs' ? 1100.0 : 500.0;

  /// Mesafe adımı (metre cinsinden).
  /// Metrik: 100m (0.1 km), Imperial: ~160.9m (0.1 mi).
  static double distanceStepMeters(String distanceUnit) =>
      distanceUnit == 'mi' ? 160.934 : 100.0;

  /// Mesafe maksimum (metre cinsinden).
  /// Metrik: 50 km, Imperial: ~50 mi (~80.5 km).
  static double distanceMaxMeters(String distanceUnit) =>
      distanceUnit == 'mi' ? 80467.0 : 50000.0;
}
