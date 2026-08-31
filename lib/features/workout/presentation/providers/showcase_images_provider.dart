// ─────────────────────────────────────────────────────
// Just One+ — Showcase (Vitrin) Görsel Provider
// Antrenman sekmesindeki 5 kartın görsel URL'lerini
// Supabase `app_settings` tablosundan çeker ve cache'ler.
// Sekme geçişlerinde yeniden sorgu atılmaz.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/repositories/app_settings_repository.dart';

// ── Supabase Key Sabitleri ──────────────────────────────
/// `app_settings.key` sütunundaki showcase key'leri.
abstract final class ShowcaseKeys {
  static const freeWorkout = 'showcase.free_workout';
  static const myRoutine = 'showcase.my_routine';
  static const personalized = 'showcase.personalized';
  static const favorites = 'showcase.favorites';
  static const activityLog = 'showcase.activity_log';
  static const exerciseLibrary = 'showcase.exercise_library';
  static const defaultWorkoutCard = 'showcase.default_workout_card';

  /// Tek sorguda tümünü çekmek için liste.
  static const all = [
    freeWorkout,
    myRoutine,
    personalized,
    favorites,
    activityLog,
    exerciseLibrary,
    defaultWorkoutCard,
  ];
}

// ── Model ───────────────────────────────────────────────
/// Vitrin kartları ve varsayılan antrenman kartı görsel URL'lerini
/// tutan immutable veri sınıfı.
///
/// URL null ise ilgili bileşen için fallback davranışı uygulanır.
class ShowcaseImages {
  final String? freeWorkoutUrl;
  final String? myRoutineUrl;
  final String? personalizedUrl;
  final String? favoritesUrl;
  final String? activityLogUrl;
  final String? exerciseLibraryUrl;
  final String? defaultWorkoutCardUrl;

  const ShowcaseImages({
    this.freeWorkoutUrl,
    this.myRoutineUrl,
    this.personalizedUrl,
    this.favoritesUrl,
    this.activityLogUrl,
    this.exerciseLibraryUrl,
    this.defaultWorkoutCardUrl,
  });

  /// Supabase'den dönen Map'ten oluşturur.
  factory ShowcaseImages.fromMap(Map<String, String> map) {
    return ShowcaseImages(
      freeWorkoutUrl: map[ShowcaseKeys.freeWorkout],
      myRoutineUrl: map[ShowcaseKeys.myRoutine],
      personalizedUrl: map[ShowcaseKeys.personalized],
      favoritesUrl: map[ShowcaseKeys.favorites],
      activityLogUrl: map[ShowcaseKeys.activityLog],
      exerciseLibraryUrl: map[ShowcaseKeys.exerciseLibrary],
      defaultWorkoutCardUrl: map[ShowcaseKeys.defaultWorkoutCard],
    );
  }

  /// Tüm URL'lerin boş olup olmadığını kontrol eder.
  bool get isEmpty =>
      freeWorkoutUrl == null &&
      myRoutineUrl == null &&
      personalizedUrl == null &&
      favoritesUrl == null &&
      activityLogUrl == null &&
      exerciseLibraryUrl == null &&
      defaultWorkoutCardUrl == null;
}

// ── Repository Provider ─────────────────────────────────
final appSettingsRepositoryProvider = Provider<AppSettingsRepository>((ref) {
  return AppSettingsRepository(Supabase.instance.client);
});

// ── Showcase Images Provider (Cache'li) ─────────────────
/// `keepAlive: true` ile sekme geçişlerinde yeniden sorgu atılmaz.
/// İlk yüklemede Supabase'den çeker, sonra bellekte tutar.
final showcaseImagesProvider = FutureProvider<ShowcaseImages>((ref) async {
  // keepAlive — sekme geçişlerinde provider dispose edilmesin.
  ref.keepAlive();

  final repository = ref.read(appSettingsRepositoryProvider);
  final map = await repository.getSettingsByKeys(ShowcaseKeys.all);
  return ShowcaseImages.fromMap(map);
});
