// Just One+ — String Uzantıları
// UI katmanında metin formatlama yardımcıları.
// ─────────────────────────────────────────────────────

/// Global String uzantıları.
extension StringExtensions on String {
  /// Her kelimenin ilk harfini büyük, geri kalanını küçük yapar.
  ///
  /// Örnek:
  /// ```dart
  /// 'archer push up'.toTitleCase // → 'Archer Push Up'
  /// 'body weight'.toTitleCase    // → 'Body Weight'
  /// 'CABLE FLY'.toTitleCase      // → 'Cable Fly'
  /// ```
  String get toTitleCase {
    if (isEmpty) return this;
    return split(' ').map((word) {
      if (word.isEmpty) return word;
      return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
    }).join(' ');
  }
}
