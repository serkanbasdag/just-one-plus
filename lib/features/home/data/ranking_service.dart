// ─────────────────────────────────────────────────────
// Just One+ — Ranking Service
// DB-Ready: Şimdilik mock, ileride Supabase entegrasyonu.
// Faz 9.25: Premium Sıralama ve Topluluk Modülü
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

// ═══════════════════════════════════════════════════
// LEADERBOARD ENTRY MODEL
// ═══════════════════════════════════════════════════

/// Liderlik tablosundaki tek bir kullanıcı satırını temsil eder.
class LeaderboardEntry {
  final String userId;
  final String fullName;
  final String? avatarUrl;
  final int rank;
  final int score;
  final bool isMasked;
  final String trend; // 'up', 'down', 'stable'
  final int trendValue;

  const LeaderboardEntry({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    required this.rank,
    required this.score,
    required this.isMasked,
    required this.trend,
    required this.trendValue,
  });
}

// ═══════════════════════════════════════════════════
// CURRENT USER STATUS MODEL
// ═══════════════════════════════════════════════════

/// Mevcut kullanıcının liderlik tablosundaki durumunu temsil eder.
class CurrentUserStatus {
  final LeaderboardEntry entry;
  final int pointsToNextRank;
  final String? nextRivalName;

  const CurrentUserStatus({
    required this.entry,
    required this.pointsToNextRank,
    this.nextRivalName,
  });
}

// ═══════════════════════════════════════════════════
// LEADERBOARD RESULT MODEL
// ═══════════════════════════════════════════════════

/// Liderlik tablosu sorgu sonucu — liste + kullanıcı durumu.
class LeaderboardResult {
  final List<LeaderboardEntry> entries;
  final CurrentUserStatus currentUser;

  const LeaderboardResult({
    required this.entries,
    required this.currentUser,
  });
}

// ═══════════════════════════════════════════════════
// NAME MASKING UTILITY
// ═══════════════════════════════════════════════════

/// Kullanıcı gizliliği için isim maskeleme fonksiyonu.
///
/// Örnek: "Ahmet Yılmaz" → "A**** Y*****"
String maskName(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  return parts.map((part) {
    if (part.isEmpty) return '';
    if (part.length == 1) return '${part[0]}*';
    return '${part[0]}${'*' * (part.length - 1)}';
  }).join(' ');
}

// ═══════════════════════════════════════════════════
// RANKING SERVICE
// ═══════════════════════════════════════════════════

/// Liderlik tablosu verilerini yönetecek servis katmanı.
/// İleride Supabase SDK çağrılarına dönüştürülecek.
class RankingService {
  /// Liderlik tablosunu getirir.
  ///
  /// [period]: 'monthly', 'yearly', 'allTime'
  /// [date]: Opsiyonel tarih filtresi (ISO 8601 string, ör: '2026-04')
  Future<LeaderboardResult> getLeaderboard(
      String period, String? date) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // final response = await supabase
      //     .from('leaderboard')
      //     .select('*, profiles(*)')
      //     .eq('period', period)
      //     .order('score', ascending: false)
      //     .limit(100);
      await Future.delayed(const Duration(milliseconds: 600));

      // ── Mock Top 100 ──
      final entries = _generateMockEntries();

      // ── Mevcut Kullanıcı (Mock: 14. sıra) ──
      const currentUserEntry = LeaderboardEntry(
        userId: 'current_user',
        fullName: 'Serkan Başdağ',
        avatarUrl: null,
        rank: 14,
        score: 2850,
        isMasked: false,
        trend: 'up',
        trendValue: 3,
      );

      // Bir üst sıradaki rakibin puanı ile fark hesapla
      final nextRival = entries.firstWhere(
        (e) => e.rank == 13,
        orElse: () => entries.last,
      );

      return LeaderboardResult(
        entries: entries,
        currentUser: CurrentUserStatus(
          entry: currentUserEntry,
          pointsToNextRank: nextRival.score - currentUserEntry.score,
          nextRivalName: nextRival.isMasked
              ? maskName(nextRival.fullName)
              : nextRival.fullName,
        ),
      );
    } catch (_) {
      // Fallback boş sonuç
      return const LeaderboardResult(
        entries: [],
        currentUser: CurrentUserStatus(
          entry: LeaderboardEntry(
            userId: 'current_user',
            fullName: 'Kullanıcı',
            rank: 0,
            score: 0,
            isMasked: false,
            trend: 'stable',
            trendValue: 0,
          ),
          pointsToNextRank: 0,
        ),
      );
    }
  }

  /// Mock veri üreteci — Top 100 liderlik tablosu.
  List<LeaderboardEntry> _generateMockEntries() {
    const mockData = [
      // Top 3 — Altın, Gümüş, Bronz
      _MockUser('Emre Yıldız', 'up', 2, false, null),
      _MockUser('Deniz Acar', 'stable', 0, false, null),
      _MockUser('Zeynep Kaya', 'up', 1, true, null),
      // 4-20
      _MockUser('Barış Özdemir', 'down', 1, false, null),
      _MockUser('Elif Güneş', 'up', 3, false, null),
      _MockUser('Can Türkmen', 'stable', 0, true, null),
      _MockUser('Selin Ak', 'up', 5, false, null),
      _MockUser('Mert Şahin', 'down', 2, false, null),
      _MockUser('Ayşe Demir', 'up', 1, true, null),
      _MockUser('Kerem Bal', 'up', 4, false, null),
      _MockUser('Naz Eren', 'stable', 0, false, null),
      _MockUser('Burak Arslan', 'down', 3, false, null),
      _MockUser('Yasemin Çelik', 'up', 2, false, null),
      _MockUser('Serkan Başdağ', 'up', 3, false, null),
      _MockUser('Ozan Korkmaz', 'down', 1, true, null),
      _MockUser('İrem Tan', 'up', 6, false, null),
      _MockUser('Arda Koç', 'stable', 0, false, null),
      _MockUser('Melis Öztürk', 'up', 1, false, null),
      _MockUser('Tuna Bayrak', 'down', 2, true, null),
      _MockUser('Pınar Sezer', 'up', 3, false, null),
    ];

    final scores = [
      5200, 4980, 4750, 4500, 4320, 4100, 3950, 3800, 3650, 3500,
      3350, 3200, 3000, 2850, 2700, 2550, 2400, 2300, 2150, 2000,
    ];

    final entries = <LeaderboardEntry>[];
    for (int i = 0; i < mockData.length; i++) {
      final m = mockData[i];
      entries.add(LeaderboardEntry(
        userId: 'user_${i + 1}',
        fullName: m.name,
        avatarUrl: m.avatarUrl,
        rank: i + 1,
        score: scores[i],
        isMasked: m.isMasked,
        trend: m.trend,
        trendValue: m.trendValue,
      ));
    }
    return entries;
  }
}

/// Mock kullanıcı verisi için yardımcı sınıf.
class _MockUser {
  final String name;
  final String trend;
  final int trendValue;
  final bool isMasked;
  final String? avatarUrl;

  const _MockUser(
      this.name, this.trend, this.trendValue, this.isMasked, this.avatarUrl);
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — tek instance.
final rankingServiceProvider = Provider<RankingService>((ref) {
  return RankingService();
});
