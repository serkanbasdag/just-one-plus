// ─────────────────────────────────────────────────────
// Just One+ — Event Riverpod Providers
// Topluluk etkinlikleri state yönetimi.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/supabase_client_provider.dart';
import '../../data/repositories/event_repository.dart';
import '../../domain/models/event_model.dart';

/// Repository provider — SupabaseClient inject edilir.
final eventRepositoryProvider = Provider<EventRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return EventRepository(client);
});

/// Yaklaşan aktif etkinlikler — Ana sayfada kullanılır.
/// Pull-to-refresh ile invalidate edilebilir.
final upcomingEventsProvider = FutureProvider<List<EventModel>>((ref) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getUpcomingEvents();
});

/// Belirli bir etkinliğe katılım durumu — family provider.
/// eventId parametresi ile her etkinlik için ayrı state tutulur.
final eventParticipationProvider =
    FutureProvider.family<bool, String>((ref, eventId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  final repo = ref.watch(eventRepositoryProvider);
  return repo.isUserParticipating(eventId, user.id);
});
