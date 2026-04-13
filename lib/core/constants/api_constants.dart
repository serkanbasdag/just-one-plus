// ─────────────────────────────────────────────────────
// Just One+ — API & Supabase Sabitleri
// Tablo adları, bucket isimleri ve RPC fonksiyonları.
// ─────────────────────────────────────────────────────

/// Supabase API ile ilgili tüm sabitler.
/// Tablo adları ve storage bucket referansları tek noktadan yönetilir.
abstract final class ApiConstants {
  // ── Supabase Bağlantı Bilgileri ──
  // NOT: Gerçek değerler --dart-define veya .env ile sağlanacak.
  // Buraya sadece varsayılan/placeholder yerleştirilir.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  // ── Tablo Adları ──
  static const String profilesTable = 'profiles';
  static const String workoutsTable = 'workouts';
  static const String subscriptionPlansTable = 'subscription_plans';
  static const String userSubscriptionsTable = 'user_subscriptions';
  static const String communityPostsTable = 'community_posts';

  // ── Storage Bucket'ları ──
  static const String avatarsBucket = 'avatars';
  static const String contentBucket = 'content';
  static const String workoutMediaBucket = 'workout_media';

  // ── RPC Fonksiyonları ──
  // TODO: Supabase Edge Functions / RPC tanımları eklenecek
}
