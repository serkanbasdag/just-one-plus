// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Giriş Noktası
// Asenkron başlatma: Supabase init + ProviderScope
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';

Future<void> main() async {
  // Flutter engine'in başlatıldığından emin ol
  WidgetsFlutterBinding.ensureInitialized();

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

  // Supabase istemcisini başlat
  await Supabase.initialize(
    url: 'BURAYA_GELECEK',
    anonKey: 'BURAYA_GELECEK',
    // TODO: Gerçek Supabase URL ve anon key --dart-define ile sağlanacak
    // TODO: Auth callback URL yapılandırması eklenecek (Deep linking)
  );

  // Uygulama başladı log'u
  debugPrint('✅ Just One+ başlatılıyor...');

  // Uygulamayı başlat — ProviderScope ile sarmalanmış
  runApp(
    const ProviderScope(
      child: JustOnePlusApp(),
    ),
  );
}
