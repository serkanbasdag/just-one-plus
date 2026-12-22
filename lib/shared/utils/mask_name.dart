// ─────────────────────────────────────────────────────
// Just One+ — İsim Maskeleme Utility
// Kullanıcı adını gizlilik moduna göre maskeler.
// ─────────────────────────────────────────────────────

/// Kullanıcı adını gizlilik moduna göre maskeler.
///
/// Her bir kelimeyi alır, ilk harfi bırakıp gerisini '*' ile değiştirir.
/// Örnek: "Serkan Başdağ" → "S***** B*****"
/// Örnek: "Ali"           → "A**"
/// Örnek: "Ayşe Gül Yılmaz" → "A*** G** Y*****"
///
/// Supabase get_leaderboard RPC'de is_masked flag'i ile
/// Flutter tarafında uygulanır.
String maskName(String fullName) {
  if (fullName.trim().isEmpty) return '';

  return fullName.split(' ').map((word) {
    if (word.isEmpty) return '';
    if (word.length == 1) return word;
    return '${word[0]}${'*' * (word.length - 1)}';
  }).join(' ');
}
