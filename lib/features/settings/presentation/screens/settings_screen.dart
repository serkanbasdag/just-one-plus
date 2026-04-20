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
import '../../../../shared/utils/legal_bottom_sheet.dart';
import '../../../profile/data/measurement_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Ayarlar ana ekranı — kategorize edilmiş menü sistemi.
///
/// Tüm menü elemanları gelecekte dinamik hale getirilebilir.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                    icon: Icons.shield_outlined,
                    title: 'Hesap Gizliliği',
                    onTap: () => context.push(AppRoutes.privacy),
                  ),
                  const SizedBox(height: 24),

                  // ── TERCİHLER ──
                  _buildSectionTitle('TERCİHLER'),
                  _buildMenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: 'Bildirim Ayarları',
                    onTap: () {
                      // TODO: Bildirim ayarları
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.language_rounded,
                    title: 'Dil Tercihi',
                    onTap: () {
                      // TODO: Dil tercihi
                    },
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
                  _buildMenuItem(
                    icon: Icons.delete_forever_outlined,
                    title: 'Hesabı Sil',
                    isDestructive: true,
                    onTap: () => _showDeleteAccountDialog(context),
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
  }) {
    final color = isDestructive ? const Color(0xFFEF4444) : Colors.white;
    final iconColor =
        isDestructive ? const Color(0xFFEF4444) : Colors.white70;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: Colors.white.withOpacity(0.05),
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
                Icon(Icons.chevron_right_rounded,
                    color: Colors.grey[700], size: 22),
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
              context: ctx,
              ref: ref,
              icon: Icons.article_outlined,
              title: 'Aydınlatma Metni (KVKK)',
              documentType: 'aydinlatma',
            ),
            const SizedBox(height: 8),
            _buildLegalOption(
              context: ctx,
              ref: ref,
              icon: Icons.verified_user_outlined,
              title: 'Açık Rıza Metni',
              documentType: 'riza',
            ),
          ],
        ),
      ),
    );
  }

  /// Yasal metin seçenek butonu.
  Widget _buildLegalOption({
    required BuildContext context,
    required WidgetRef ref,
    required IconData icon,
    required String title,
    required String documentType,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pop(); // Seçim sheet'ini kapat
          final futureText = ref
              .read(measurementServiceProvider)
              .fetchLegalText(documentType);
          showLegalBottomSheet(
            context: context,
            title: documentType == 'aydinlatma'
                ? 'Aydınlatma Metni'
                : 'Açık Rıza Metni',
            futureText: futureText,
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

  /// Hesap silme dialog.
  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Hesabı Sil',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Bu işlem geri alınamaz. Tüm verileriniz kalıcı olarak silinecektir. Devam etmek istiyor musunuz?',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: Colors.grey[400],
            height: 1.5,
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
              // TODO: Hesap silme API çağrısı
            },
            child: Text(
              'Hesabı Sil',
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
