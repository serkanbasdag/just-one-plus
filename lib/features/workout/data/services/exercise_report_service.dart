// ─────────────────────────────────────────────────────
// Just One+ — Exercise Report Service
// Supabase `exercise_reports` tablosuna insert-only erişim.
// Spam koruması: 23505 (Unique Violation) handle edilir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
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

      // ── Güvenlik Guard: Gerçek Supabase session yoksa işlem yapma ──
      if (userId == null) {
        return const ReportResult(
          success: false,
          message: 'Bu özelliği kullanabilmek için kayıtlı kullanıcı girişi yapmalısınız. (Demo modunda kullanılamaz)',
        );
      }

      await _client.from('exercise_reports').insert({
        'user_id': userId,
        'exercise_id': exerciseId,
        'message': message,
      });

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
      // GÜVENLİK: Ham DB hata mesajını kullanıcıya gösterme
      debugPrint('⚠️ ExerciseReport PostgrestException: ${e.code} - ${e.message}');
      return const ReportResult(
        success: false,
        message: 'Bildirim gönderilemedi. Lütfen tekrar deneyin.',
      );
    } catch (e) {
      return const ReportResult(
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
