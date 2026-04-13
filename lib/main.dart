// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Giriş Noktası
// Supabase başlatma + ProviderScope ile sarmalanmış
// MaterialApp.router iskeleti.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/constants/api_constants.dart';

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
    url: ApiConstants.supabaseUrl,
    anonKey: ApiConstants.supabaseAnonKey,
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
