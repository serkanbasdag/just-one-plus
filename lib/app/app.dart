// ─────────────────────────────────────────────────────
// Just One+ — Ana Uygulama Widget'ı
// ProviderScope → MaterialApp.router iskeleti.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../router.dart';

/// Uygulamanın kök widget'ı.
/// Tema, yönlendirme ve global yapılandırma burada tanımlanır.
class JustOnePlusApp extends StatelessWidget {
  const JustOnePlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // Uygulama başlığı
      title: 'Just One+',

      // Debug banner'ını gizle
      debugShowCheckedModeBanner: false,

      // Premium karanlık tema
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,

      // GoRouter entegrasyonu
      routerConfig: appRouter,
    );
  }
}
