// ─────────────────────────────────────────────────────
// Just One+ — Rate Limiter Utility
// İstemci tarafında brute-force ve spam koruması.
//
// GÜVENLİK: Sunucu tarafı rate limiting'in yerini almaz,
// ek bir koruma katmanıdır (defence-in-depth).
// ─────────────────────────────────────────────────────

/// Basit cooldown tabanlı rate limiter.
///
/// Kullanım:
/// ```dart
/// final _limiter = RateLimiter(cooldown: Duration(seconds: 3));
///
/// Future<void> doAction() async {
///   if (!_limiter.canProceed) {
///     showError('Çok hızlı deniyorsunuz. Lütfen bekleyin.');
///     return;
///   }
///   // ... işlemi yap
/// }
/// ```
class RateLimiter {
  final Duration cooldown;
  DateTime? _lastCall;

  RateLimiter({this.cooldown = const Duration(seconds: 2)});

  /// Cooldown süresi dolmuş mu?
  /// `true` → işlem yapılabilir, zaman damgası güncellenir.
  /// `false` → çok erken, işlem engellenmeli.
  bool get canProceed {
    final now = DateTime.now();
    if (_lastCall != null && now.difference(_lastCall!) < cooldown) {
      return false;
    }
    _lastCall = now;
    return true;
  }

  /// Kalan bekleme süresi (sıfırsa cooldown dolmuş).
  Duration get remainingCooldown {
    if (_lastCall == null) return Duration.zero;
    final elapsed = DateTime.now().difference(_lastCall!);
    final remaining = cooldown - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Limiter'ı sıfırla (örn: başarılı işlem sonrası).
  void reset() => _lastCall = null;
}
