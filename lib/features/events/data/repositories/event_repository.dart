// ─────────────────────────────────────────────────────
// Just One+ — Event Repository (Supabase)
// community_events & event_participants tabloları.
// Supabase trigger: INSERT/DELETE → current_attendees
// otomatik güncellenir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/event_model.dart';

/// Topluluk etkinlikleri veri erişim katmanı.
class EventRepository {
  final SupabaseClient _client;

  EventRepository(this._client);

  /// Aktif, devam eden veya henüz başlamamış etkinlikleri getirir.
  /// event_date'e göre artan sırada sıralanır (en yakın önce).
  ///
  /// Önemli: Sadece event_date >= now() filtresi devam eden etkinlikleri
  /// kaçırır (15:15 başlangıçlı etkinlik 15:16'da düşer).
  /// Çözüm: Son 24 saatteki etkinlikleri çek, client-side'da
  /// (event_date + duration_minutes) >= now kontrolü yap.
  Future<List<EventModel>> getUpcomingEvents() async {
    try {
      // Son 24 saat öncesinden itibaren tüm aktif etkinlikleri çek.
      // Bu, devam eden etkinliklerin (started but not ended) de
      // gelmesini garanti eder. Client-side filtre ile süresi
      // dolmuş olanlar elenecek.
      final cutoff = DateTime.now()
          .toUtc()
          .subtract(const Duration(hours: 24))
          .toIso8601String();

      final List<dynamic> response = await _client
          .from('community_events')
          .select()
          .eq('is_active', true)
          .gte('event_date', cutoff)
          .order('event_date', ascending: true);

      final now = DateTime.now().toUtc();

      return response
          .map((json) => EventModel.fromJson(json as Map<String, dynamic>))
          .where((event) {
            // ── Client-side filtre ──
            // Etkinlik henüz bitmemişse göster:
            // eventDate + durationMinutes > now
            return now.isBefore(event.endDate);
          })
          .toList();
    } on TypeError catch (e) {
      debugPrint('[Events] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[Events] getUpcomingEvents error: $e');
      return [];
    }
  }

  /// Tek bir etkinliği ID ile getirir.
  /// Deep link / push notification senaryolarında kullanılır.
  Future<EventModel?> getEventById(String id) async {
    try {
      final response = await _client
          .from('community_events')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      return EventModel.fromJson(response);
    } on TypeError catch (e) {
      debugPrint('[Events] DDC TypeError getEventById: $e');
      return null;
    } catch (e) {
      debugPrint('[Events] getEventById error: $e');
      return null;
    }
  }

  /// Kullanıcının belirli bir etkinliğe katılıp katılmadığını kontrol eder.
  Future<bool> isUserParticipating(String eventId, String userId) async {
    try {
      final response = await _client
          .from('event_participants')
          .select('id')
          .eq('event_id', eventId)
          .eq('user_id', userId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      debugPrint('[Events] isUserParticipating error: $e');
      return false;
    }
  }

  /// Etkinliğe katıl — event_participants tablosuna INSERT.
  /// Supabase trigger current_attendees'i otomatik artırır.
  Future<void> joinEvent(String eventId, String userId) async {
    try {
      await _client.from('event_participants').insert({
        'event_id': eventId,
        'user_id': userId,
      });
      debugPrint('✅ [Events] Etkinliğe katılım başarılı: $eventId');
    } catch (e) {
      debugPrint('❌ [Events] joinEvent error: $e');
      rethrow;
    }
  }

  /// Etkinlikten vazgeç — event_participants tablosundan DELETE.
  /// Supabase trigger current_attendees'i otomatik azaltır.
  Future<void> leaveEvent(String eventId, String userId) async {
    try {
      await _client
          .from('event_participants')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', userId);
      debugPrint('✅ [Events] Etkinlikten ayrılma başarılı: $eventId');
    } catch (e) {
      debugPrint('❌ [Events] leaveEvent error: $e');
      rethrow;
    }
  }
}
