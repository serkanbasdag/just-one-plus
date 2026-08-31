import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/performance_history_model.dart';
import '../../data/models/league_model.dart';
import '../../data/repositories/league_repository.dart';

/// Tüm performans geçmişi (tüm sezonlar birleşik).
final performanceHistoryProvider = FutureProvider<List<PerformanceWeekModel>>((ref) async {
  final rawData = await ref.watch(leagueRepositoryProvider).getPerformanceHistory();
  return rawData.map((json) => PerformanceWeekModel.fromJson(json)).toList();
});

/// Kullanılabilir sezonlar listesi.
final availableSeasonsProvider = FutureProvider<List<SeasonModel>>((ref) {
  return ref.watch(leagueRepositoryProvider).getAllSeasons();
});
