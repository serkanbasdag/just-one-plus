// ─────────────────────────────────────────────────────
// Just One+ — Ana Uygulama Widget'ı
// MaterialApp.router + Dark tema + GoRouter (Riverpod)
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme/app_theme.dart';
import 'router.dart';

/// Uygulamanın kök widget'ı.
/// Tema, yönlendirme ve global yapılandırma burada tanımlanır.
class JustOnePlusApp extends ConsumerWidget {
  const JustOnePlusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      // Uygulama başlığı
      title: 'Just One+',

      // Debug banner'ını gizle
      debugShowCheckedModeBanner: false,

      // Türkçe lokalizasyon desteği
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('en', 'US'),
      ],
      locale: const Locale('tr', 'TR'),

      // Premium karanlık tema — Tek ve varsayılan
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,

      // GoRouter entegrasyonu (Riverpod üzerinden)
      routerConfig: router,
    );
  }
}
