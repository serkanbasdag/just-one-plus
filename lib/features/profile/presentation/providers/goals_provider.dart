// ─────────────────────────────────────────────────────
// Just One+ — Goals Provider
// Riverpod state yönetimi — Kişisel hedefler.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/goals_repository.dart';

/// Kullanıcının kişisel hedeflerini asenkron çeker.
/// Hedefler güncellendiğinde invalidate edilerek yeniden fetch eder.
final goalsProvider = FutureProvider<UserGoals>((ref) async {
  final repo = ref.read(goalsRepositoryProvider);
  return repo.fetchGoals();
});
