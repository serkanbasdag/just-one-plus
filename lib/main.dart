// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Giriş Noktası (Failsafe)
// Zırhlı başlatma mimarisi: Hiçbir exception uygulamayı
// iOS seviyesinde çökertmez. Hata olursa ekranda gösterir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/env_config.dart';

void main() {
  // ══════════════════════════════════════════════════════
  // ADIM 1: Flutter engine — SENKRON, hata fırlatmaz.
  // ══════════════════════════════════════════════════════
  WidgetsFlutterBinding.ensureInitialized();

  // ══════════════════════════════════════════════════════
  // ADIM 2: Asenkron başlatmayı güvenli bir şekilde çalıştır.
  // Her şeyi try/catch içine alarak, bir hata olursa
  // iOS crash yerine ekranda Error UI göster.
  // ══════════════════════════════════════════════════════
  _bootstrapApp();
}

/// Asenkron başlatma sekansı — tamamen failsafe.
/// Hata olursa kırmızı Error UI render eder, KESİNLİKLE çökmez.
Future<void> _bootstrapApp() async {
  try {
    // ── Türkçe locale ──
    await initializeDateFormatting('tr_TR', null);

    // ── Platform-native ayarlar (web'de desteklenmez) ──
    if (!kIsWeb) {
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      );
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }

    // ── Çevre değişkenlerini yükle ──
    await dotenv.load(fileName: '.env');
    debugPrint('🔐 Çevre değişkenleri yüklendi.');

    // ── Supabase istemcisini başlat ──
    // Guard: Tekrar başlatma durumunda (kill → reopen) crash'ı önle.
    try {
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        anonKey: EnvConfig.supabaseAnonKey,
      );
      debugPrint('🚀 Supabase bağlantısı kuruldu.');
    } catch (e) {
      // Zaten başlatılmışsa devam et (kill → reopen senaryosu)
      debugPrint('⚠️ Supabase init: $e (muhtemelen zaten başlatılmış)');
    }

    // ══════════════════════════════════════════════════
    // BAŞARI: Normal uygulamayı başlat
    // ══════════════════════════════════════════════════
    debugPrint('✅ Just One+ başlatılıyor...');
    runApp(
      const ProviderScope(
        child: JustOnePlusApp(),
      ),
    );
  } catch (error, stackTrace) {
    // ══════════════════════════════════════════════════
    // HATA: iOS crash OLMAZ — hatayı ekranda gösterir.
    // Debugger bağlanamasa bile hatayı okuyabiliriz.
    // ══════════════════════════════════════════════════
    debugPrint('💀 FATAL INIT ERROR: $error');
    debugPrint('$stackTrace');

    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.redAccent,
                      size: 64,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Just One+ — Fatal Init Error',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Uygulama başlatılırken kritik bir hata oluştu.\n'
                      'Aşağıdaki detayları geliştirici ile paylaşın:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.redAccent.withOpacity(0.3),
                        ),
                      ),
                      child: SelectableText(
                        '${error.runtimeType}: $error\n\n$stackTrace',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                          fontFamily: 'Courier',
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
