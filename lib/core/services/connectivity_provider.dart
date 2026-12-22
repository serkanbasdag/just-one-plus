// ─────────────────────────────────────────────────────
// Just One+ — Connectivity Provider (Stream-Bazlı)
// Çift katmanlı bağlantı kontrolü:
//  1. connectivity_plus → Ağ arayüzü değişimlerini anında yakalar
//  2. DNS Lookup → Gerçek internet erişimini doğrular
//
// Hard Block: İnternet yoksa uygulama global overlay ile bloklanır.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:io' show InternetAddress, SocketException;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ═══════════════════════════════════════════════════════
// 1. STREAM NOTIFIER — Global Bağlantı Durumu
// ═══════════════════════════════════════════════════════

/// Global bağlantı durumunu gerçek zamanlı izleyen StreamNotifier.
///
/// `connectivityStatusProvider.watch()` ile herhangi bir widget
/// bağlantı durumuna reaktif olarak tepki verebilir.
///
/// Çift katmanlı doğrulama:
/// - connectivity_plus stream → Ağ arayüzü (WiFi, mobile, none)
/// - DNS lookup → Gerçek internet erişimi
class ConnectivityNotifier extends AsyncNotifier<bool> {
  late final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  FutureOr<bool> build() async {
    _connectivity = Connectivity();

    // İlk durum kontrolü
    final initial = await _checkRealConnectivity();

    // Stream dinlemeye başla
    _subscription = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
    );

    // Provider dispose olduğunda subscription'ı temizle
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    return initial;
  }

  /// connectivity_plus stream callback'i.
  /// Ağ arayüzü değiştiğinde çağrılır.
  Future<void> _onConnectivityChanged(List<ConnectivityResult> results) async {
    // Hiç bağlantı yoksa → anında offline
    if (results.contains(ConnectivityResult.none) || results.isEmpty) {
      debugPrint('🌐 [Connectivity] Ağ arayüzü: NONE → offline');
      state = const AsyncData(false);
      return;
    }

    // Ağ arayüzü var → gerçek internet erişimini doğrula
    debugPrint('🌐 [Connectivity] Ağ arayüzü değişti: $results → doğrulanıyor...');
    final isOnline = await _checkRealConnectivity();
    state = AsyncData(isOnline);
  }

  /// DNS lookup ile gerçek internet erişimini doğrular.
  /// WiFi bağlı olsa bile captive portal / router arızası durumlarını yakalar.
  Future<bool> _checkRealConnectivity() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      final isOnline = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      debugPrint('🌐 [Connectivity] DNS lookup → ${isOnline ? 'ONLINE ✅' : 'OFFLINE ❌'}');
      return isOnline;
    } on SocketException catch (_) {
      debugPrint('🌐 [Connectivity] DNS lookup → OFFLINE ❌ (SocketException)');
      return false;
    } on TimeoutException catch (_) {
      debugPrint('🌐 [Connectivity] DNS lookup → OFFLINE ❌ (Timeout)');
      return false;
    } catch (e) {
      debugPrint('🌐 [Connectivity] DNS lookup → OFFLINE ❌ ($e)');
      return false;
    }
  }

  /// Manuel "Yeniden Dene" — kullanıcı butona bastığında çağrılır.
  /// Bağlantıyı tekrar kontrol eder ve state'i günceller.
  Future<void> retryConnection() async {
    debugPrint('🌐 [Connectivity] Manuel yeniden deneme...');
    state = const AsyncLoading();
    final isOnline = await _checkRealConnectivity();
    state = AsyncData(isOnline);
  }
}

/// Global bağlantı durumu provider'ı.
/// `true` = online, `false` = offline.
///
/// Kullanım:
/// ```dart
/// final status = ref.watch(connectivityStatusProvider);
/// status.when(
///   data: (isOnline) => ...,
///   loading: () => ...,
///   error: (e, s) => ...,
/// );
/// ```
final connectivityStatusProvider =
    AsyncNotifierProvider<ConnectivityNotifier, bool>(
  ConnectivityNotifier.new,
);

// ═══════════════════════════════════════════════════════
// 2. GERİYE UYUMLULUK — Mevcut OfflineBanner için
// ═══════════════════════════════════════════════════════

/// Mevcut `OfflineBanner` widget'ının beklediği `FutureProvider<bool>` arayüzü.
/// Artık stream-bazlı `connectivityStatusProvider`'a bağlı.
final isOnlineProvider = Provider<AsyncValue<bool>>((ref) {
  return ref.watch(connectivityStatusProvider);
});
