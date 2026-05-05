// ─────────────────────────────────────────────────────
// Just One+ — Exercise Report Service
// Supabase `exercise_reports` tablosuna insert-only erişim.
// Spam koruması: 23505 (Unique Violation) handle edilir.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servis sonucu — başarı/hata durumunu taşır.
class ReportResult {
  final bool success;
  final String message;

  const ReportResult({required this.success, required this.message});
}

/// Supabase `exercise_reports` tablosuna insert işlemi yapar.
class ExerciseReportService {
  final SupabaseClient _client;

  ExerciseReportService(this._client);

  /// Egzersiz hata bildirimi gönderir.
  ///
  /// [exerciseId] — Raporlanan egzersizin UUID'si.
  /// [message] — Kullanıcının girdiği açıklama metni.
  ///
  /// Dönüş:
  /// - Başarılı: `ReportResult(success: true, ...)`
  /// - Aynı gün tekrar bildirim: `ReportResult(success: false, ...)` — 23505 yakalanır
  /// - Genel hata: `ReportResult(success: false, ...)`
  Future<ReportResult> submitReport({
    required String exerciseId,
    required String message,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;

      // Auth session yoksa (demo mode) → RLS bypass ile gönder
      if (userId == null) {
        // Demo modda: user_id olmadan gönder, RLS anon policy kabul eder
        await _client.from('exercise_reports').insert({
          'exercise_id': exerciseId,
          'message': message,
          'status': 'pending',
        });
      } else {
        // Gerçek oturum: RLS user_id eşleşmesi sağlanır
        await _client.from('exercise_reports').insert({
          'user_id': userId,
          'exercise_id': exerciseId,
          'message': message,
        });
      }

      return const ReportResult(
        success: true,
        message: 'Bildiriminiz başarıyla alındı. Teşekkür ederiz!',
      );
    } on PostgrestException catch (e) {
      // ── 23505: Unique Violation — Günlük spam koruması ──
      if (e.code == '23505') {
        return const ReportResult(
          success: false,
          message: 'Bu egzersiz için bugün zaten bir bildirim gönderdiniz.',
        );
      }
      return ReportResult(
        success: false,
        message: 'Bir hata oluştu: ${e.message}',
      );
    } catch (e) {
      return ReportResult(
        success: false,
        message: 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
      );
    }
  }
}

/// Riverpod Provider — Supabase client'ı enjekte eder.
final exerciseReportServiceProvider = Provider<ExerciseReportService>((ref) {
  return ExerciseReportService(Supabase.instance.client); // ignore: prefer_const_constructors
});
