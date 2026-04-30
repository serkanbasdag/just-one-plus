// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Giriş Noktası
// Asenkron başlatma: dotenv → Supabase → ProviderScope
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

Future<void> main() async {
  // Flutter engine'in başlatıldığından emin ol (İLK SATIR — kritik)
  final binding = WidgetsFlutterBinding.ensureInitialized();

  // iOS'ta ilk frame çizilene kadar native splash'ı tut
  // (beyaz ekran flaşını önler)
  binding.deferFirstFrame();

  // Türkçe tarih formatı locale verisini başlat
  await initializeDateFormatting('tr_TR', null);

  // Platform-native ayarlar (web'de desteklenmez)
  if (!kIsWeb) {
    // Durum çubuğu stilini ayarla (koyu tema için açık ikonlar)
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    // Desteklenen yönlendirmeleri kısıtla (sadece dikey)
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  // Çevre değişkenlerini yükle (.env dosyasından)
  await dotenv.load(fileName: '.env');
  debugPrint('🔐 Çevre değişkenleri yüklendi.');

  // Supabase istemcisini başlat (anahtarlar EnvConfig üzerinden gelir)
  await Supabase.initialize(
    url: EnvConfig.supabaseUrl,
    anonKey: EnvConfig.supabaseAnonKey,
    // TODO: Auth callback URL yapılandırması eklenecek (Deep linking)
  );
  debugPrint('🚀 Supabase bağlantısı kuruldu.');

  // Uygulama başladı log'u
  debugPrint('Just One+ başlatılıyor...');

  // Tüm async başlatmalar tamamlandı — ilk frame'i serbest bırak
  // (iOS beyaz ekran flaşını önleyen deferFirstFrame'in karşılığı)
  binding.allowFirstFrame();

  // Uygulamayı başlat — ProviderScope ile sarmalanmış
  runApp(
    const ProviderScope(
      child: JustOnePlusApp(),
    ),
  );
}
