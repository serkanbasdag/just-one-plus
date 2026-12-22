// ─────────────────────────────────────────────────────
// Just One+ — Ayarlar Ekranı
// Premium dark mode, kategorize edilmiş menü yapısı.
// DB-Ready: İleride Supabase entegrasyonuyla
// ayarlar uzak sunucudan çekilecek.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router.dart';
import '../../../../shared/data/legal_repository.dart';
import '../../../../shared/utils/legal_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/providers/unit_preference_provider.dart';
import '../../../../core/network/supabase_client_provider.dart';
import '../../../profile/data/profile_stats_repository.dart';
import 'package:flutter/services.dart';

/// Ayarlar ana ekranı — kategorize edilmiş menü sistemi.
///
/// Tüm menü elemanları gelecekte dinamik hale getirilebilir.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weightUnit = ref.watch(weightUnitProvider);
    final distanceUnit = ref.watch(distanceUnitProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  // ── HESAP VE GÜVENLİK ──
                  _buildSectionTitle('HESAP VE GÜVENLİK'),
                  _buildMenuItem(
                    icon: Icons.manage_accounts_outlined,
                    title: 'Hesap Yönetimi',
                    onTap: () => context.push(AppRoutes.privacy),
                  ),
                  const SizedBox(height: 24),

                  // ── TERCİHLER ──
                  _buildSectionTitle('TERCİHLER'),
                  _buildUnitMenuItem(
                    context: context,
                    ref: ref,
                    icon: Icons.fitness_center_rounded,
                    title: 'Ağırlık Birimi',
                    currentValue: weightUnit,
                    options: const ['kg', 'lbs'],
                    onSelected: (value) async {
                      final user = ref.read(currentUserProvider);
                      if (user == null) return;
                      await ref.read(profileStatsRepositoryProvider).updateUnitPreferences(
                        user.id,
                        weightUnit: value,
                      );
                      ref.invalidate(unitPreferenceProvider);
                      ref.invalidate(currentProfileProvider);
                      
                      HapticFeedback.mediumImpact();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ağırlık birimi güncellendi'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                  ),
                  _buildUnitMenuItem(
                    context: context,
                    ref: ref,
                    icon: Icons.straighten_rounded,
                    title: 'Mesafe Birimi',
                    currentValue: distanceUnit,
                    options: const ['km', 'mi'],
                    displayLabels: const {'mi': 'mil', 'km': 'km'},
                    onSelected: (value) async {
                      final user = ref.read(currentUserProvider);
                      if (user == null) return;
                      await ref.read(profileStatsRepositoryProvider).updateUnitPreferences(
                        user.id,
                        distanceUnit: value,
                      );
                      ref.invalidate(unitPreferenceProvider);
                      ref.invalidate(currentProfileProvider);
                      
                      HapticFeedback.mediumImpact();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Mesafe birimi güncellendi'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: 'Bildirim Ayarları',
                    onTap: () => context.push(AppRoutes.notificationSettings),
                  ),
                  _buildMenuItem(
                    icon: Icons.language_rounded,
                    title: 'Dil Tercihi',
                    onTap: () {},
                    isComingSoon: true,
                  ),
                  const SizedBox(height: 24),

                  // ── DESTEK VE YASAL ──
                  _buildSectionTitle('DESTEK VE YASAL'),
                  _buildMenuItem(
                    icon: Icons.headset_mic_outlined,
                    title: 'Bize Ulaşın',
                    onTap: () => _openWhatsApp(context),
                  ),
                  _buildMenuItem(
                    icon: Icons.description_outlined,
                    title: 'Sözleşmeler ve KVKK',
                    onTap: () => _showLegalTexts(context, ref),
                  ),
                  const SizedBox(height: 24),

                  // ── HESAP İŞLEMLERİ ──
                  _buildSectionTitle('HESAP İŞLEMLERİ'),
                  _buildMenuItem(
                    icon: Icons.logout_rounded,
                    title: 'Çıkış Yap',
                    isDestructive: true,
                    onTap: () => _showLogoutDialog(context, ref),
                  ),

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Üst başlık — geri butonu + sayfa başlığı.
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 4),
          Text(
            'Ayarlar',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Section başlığı — soluk gri, küçük font.
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  /// Menü elemanı — ikon, başlık, sağda chevron.
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
    bool isComingSoon = false,
  }) {
    final color = isDestructive
        ? const Color(0xFFEF4444)
        : isComingSoon
            ? Colors.white38
            : Colors.white;
    final iconColor = isDestructive
        ? const Color(0xFFEF4444)
        : isComingSoon
            ? Colors.white24
            : Colors.white70;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isComingSoon ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.white.withValues(alpha: 0.05),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ),
                if (isComingSoon)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3498DB).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Yakında',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF3498DB),
                      ),
                    ),
                  )
                else
                  Icon(Icons.chevron_right_rounded,
                      color: Colors.grey[700], size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Birim seçimi için alt menü elemanı.
  Widget _buildUnitMenuItem({
    required BuildContext context,
    required WidgetRef ref,
    required IconData icon,
    required String title,
    required String currentValue,
    required List<String> options,
    required Function(String) onSelected,
    Map<String, String>? displayLabels,
  }) {
    String displayFor(String val) => displayLabels?[val] ?? val;
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              builder: (ctx) => Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[700],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ...options.map((option) {
                      final isSelected = option == currentValue;
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            Navigator.of(ctx).pop();
                            if (option != currentValue) {
                              onSelected(option);
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 16),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF3498DB).withValues(alpha: 0.15)
                                  : Colors.grey[850],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF3498DB)
                                    : Colors.grey[800]!,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  displayFor(option),
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? const Color(0xFF3498DB)
                                        : Colors.white,
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle_rounded,
                                      color: Color(0xFF3498DB), size: 20),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.white.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Row(
              children: [
                Icon(icon, color: Colors.white70, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    displayFor(currentValue),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[300],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Sözleşmeler ve KVKK — KVKK metinlerini seçtiren dialog.
  void _showLegalTexts(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[700],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Yasal Metinler',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            _buildLegalOption(
              sheetContext: ctx,
              parentContext: context,
              ref: ref,
              icon: Icons.description_outlined,
              title: 'Kullanıcı Sözleşmesi',
              documentType: LegalDocType.termsOfService,
            ),
            const SizedBox(height: 8),
            _buildLegalOption(
              sheetContext: ctx,
              parentContext: context,
              ref: ref,
              icon: Icons.article_outlined,
              title: 'Aydınlatma Metni (KVKK)',
              documentType: LegalDocType.privacyPolicy,
            ),
            const SizedBox(height: 8),
            _buildLegalOption(
              sheetContext: ctx,
              parentContext: context,
              ref: ref,
              icon: Icons.verified_user_outlined,
              title: 'Açık Rıza Metni',
              documentType: LegalDocType.explicitConsent,
            ),
          ],
        ),
      ),
    );
  }

  /// Yasal metin seçenek butonu.
  Widget _buildLegalOption({
    required BuildContext sheetContext,
    required BuildContext parentContext,
    required WidgetRef ref,
    required IconData icon,
    required String title,
    required String documentType,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(sheetContext).pop(); // Seçim sheet'ini kapat
          showLegalBottomSheet(
            context: parentContext,
            ref: ref,
            documentType: documentType,
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.grey[850],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[800]!),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white70, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: Colors.grey[600], size: 20),
            ],
          ),
        ),
      ),
    );
  }

  /// Çıkış yap dialog.

  /// WhatsApp üzerinden destek hattına yönlendirme.
  /// Evrensel link: iOS ve Android'de sorunsuz çalışır.
  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = Uri.parse('https://wa.me/905335644346');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.grey[900],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              'WhatsApp açılamadı',
              style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.grey[900],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              'WhatsApp açılamadı',
              style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
            ),
          ),
        );
      }
    }
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Çıkış Yap',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Hesabınızdan çıkış yapmak istediğinize emin misiniz?',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: Colors.grey[400],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'İptal',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authControllerProvider.notifier).logout();
            },
            child: Text(
              'Çıkış Yap',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: const Color(0xFFEF4444),
              ),
            ),
          ),
        ],
      ),
    );
  }

}

