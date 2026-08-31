// ─────────────────────────────────────────────────────
// Just One+ — Connectivity Provider
// Supabase bağlantı durumunu basit bir ping ile kontrol eder.
// Ağır RPC çağrısı YAPILMAZ — sadece profiles select limit 1.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Ağ bağlantı durumu — true = online, false = offline.
/// Rapor sayfası açılırken 1 kez kontrol edilir.
final isOnlineProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return false;

    // Çok hafif ping — profiles tablosundan sadece id, limit 1
    await Supabase.instance.client
        .from('profiles')
        .select('id')
        .eq('id', userId)
        .limit(1)
        .single()
        .timeout(const Duration(seconds: 5));
    return true;
  } catch (_) {
    return false;
  }
});
