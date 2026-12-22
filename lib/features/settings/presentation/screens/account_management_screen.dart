// ─────────────────────────────────────────────────────
// Just One+ — Hesap Yönetimi Ekranı
// Gizli hesap modu + Hard-Confirm hesap silme.
// Eski PrivacyScreen'in genişletilmiş hali.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/router.dart';
import '../../../../shared/utils/mask_name.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/data/profile_stats_repository.dart';

/// Hesap yönetimi ekranı — gizli hesap modu + hesap silme (Hard-Confirm).
class AccountManagementScreen extends ConsumerStatefulWidget {
  const AccountManagementScreen({super.key});

  @override
  ConsumerState<AccountManagementScreen> createState() =>
      _AccountManagementScreenState();
}

class _AccountManagementScreenState
    extends ConsumerState<AccountManagementScreen> {
  bool _isPrivateAccount = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _loadPrivacySetting();
  }

  /// Supabase'den mevcut gizlilik ayarını yükler.
  Future<void> _loadPrivacySetting() async {
    final profileAsync = ref.read(currentProfileProvider);
    profileAsync.whenData((UserProfile profile) {
      if (mounted) {
        setState(() {
          _isPrivateAccount = profile.isPrivacyEnabled;
          _isInitialized = true;
        });
      }
    });
    // Eğer future henüz tamamlanmadıysa, await ile bekle
    if (!_isInitialized) {
      try {
        final profile = await ref.read(currentProfileProvider.future);
        if (mounted) {
          setState(() {
            _isPrivateAccount = profile.isPrivacyEnabled;
            _isInitialized = true;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isInitialized = true);
      }
    }
  }

  /// Gizlilik ayarını Supabase'de günceller.
  Future<void> _updatePrivacy(bool value) async {
    setState(() => _isPrivateAccount = value);

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    final success = await ref
        .read(profileStatsRepositoryProvider)
        .updatePrivacy(userId, value);

    if (!success && mounted) {
      // Hata durumunda geri al
      setState(() => _isPrivateAccount = !value);
    }

    // Provider cache'ini invalidate et
    ref.invalidate(currentProfileProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  // ── Gizli Hesap Bölümü ──
                  _buildPrivacySwitch(),
                  const SizedBox(height: 16),
                  _buildExplanation(),
                  const SizedBox(height: 32),
                  if (_isPrivateAccount) _buildPreviewCard(),
                  if (_isPrivateAccount) const SizedBox(height: 32),

                  // ── Alt boşluk + Hesabı Sil butonu ──
                  const SizedBox(height: 48),
                  _buildDeleteAccountButton(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════

  /// Üst başlık — geri butonu + sayfa başlığı.
  Widget _buildHeader() {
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
            'Hesap Yönetimi',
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

  // ═══════════════════════════════════════════════════
  // GİZLİ HESAP BÖLÜMLERİ
  // ═══════════════════════════════════════════════════

  /// Gizli hesap switch widget'ı.
  Widget _buildPrivacySwitch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isPrivateAccount
              ? const Color(0xFF00E5FF).withValues(alpha: 0.3)
              : Colors.grey[800]!,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: SwitchListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          secondary: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _isPrivateAccount
                  ? const Color(0xFF00E5FF).withValues(alpha: 0.12)
                  : Colors.grey[800],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _isPrivateAccount
                  ? Icons.lock_rounded
                  : Icons.lock_open_rounded,
              color: _isPrivateAccount
                  ? const Color(0xFF00E5FF)
                  : Colors.grey[500],
              size: 20,
            ),
          ),
          title: Text(
            'Gizli Hesap',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          subtitle: Text(
            _isPrivateAccount ? 'Aktif' : 'Pasif',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: _isPrivateAccount
                  ? const Color(0xFF00E5FF)
                  : Colors.grey[600],
            ),
          ),
          value: _isPrivateAccount,
          onChanged: _updatePrivacy,
          activeThumbColor: const Color(0xFF00E5FF),
          inactiveTrackColor: Colors.grey[800],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  /// Açıklama metni.
  Widget _buildExplanation() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900]?.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[850] ?? Colors.grey[800]!),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              color: Colors.grey[600], size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Hesabınızı gizlediğinizde, sıralama tablolarında ve '
              'ortak alanlarda isminiz S***** B***** şeklinde '
              'maskelenerek gösterilir.',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.grey[500],
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Maskeleme önizleme kartı — switch aktifken görünür.
  Widget _buildPreviewCard() {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.valueOrNull ?? UserProfile.placeholder;
    final exampleName =
        profile.fullName.isNotEmpty ? profile.fullName : 'Kullanıcı';
    final masked = maskName(exampleName);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _isPrivateAccount ? 1.0 : 0.0,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF00E5FF).withValues(alpha: 0.08),
              Colors.grey[900]!,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ÖNİZLEME',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF00E5FF),
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: Color(0xFF00E5FF), size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sıralama Tablosu',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        masked,
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '🔒 Gizli',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF00E5FF),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HESABI SİL — HARD CONFIRM
  // ═══════════════════════════════════════════════════

  /// Sayfanın en altındaki "Hesabı Sil" butonu.
  Widget _buildDeleteAccountButton() {
    return Center(
      child: TextButton.icon(
        onPressed: () => _showHardConfirmDeleteDialog(),
        icon: const Icon(
          Icons.delete_outline_rounded,
          size: 16,
          color: Color(0xFFEF4444),
        ),
        label: Text(
          'Hesabı Sil',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFFEF4444),
          ),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
    );
  }

  /// Hard-Confirm hesap silme dialog'u.
  ///
  /// Kullanıcının "SİL" yazmasını zorunlu kılarak
  /// kaza eseri hesap silmelerini önler.
  void _showHardConfirmDeleteDialog() {
    final textController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        var isDeleting = false;

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final isConfirmed = textController.text == 'SİL';

            return AlertDialog(
              backgroundColor: Colors.grey[900],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFEF4444),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Hesabı Sil',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bu işlem geri alınamaz. Hesabınızı ve tüm '
                    'verilerinizi kalıcı olarak silmek istediğinizi '
                    'onaylamak için aşağıdaki kutuya \'SİL\' yazın.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.grey[400],
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: textController,
                    enabled: !isDeleting,
                    onChanged: (_) => setDialogState(() {}),
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: 'SİL',
                      hintStyle: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[700],
                        letterSpacing: 2,
                      ),
                      filled: true,
                      fillColor: Colors.grey[850] ?? Colors.grey[800],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isConfirmed
                              ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                              : Colors.grey[700]!,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isConfirmed
                              ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                              : Colors.grey[700]!,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isConfirmed
                              ? const Color(0xFFEF4444)
                              : Colors.grey[500]!,
                          width: 1.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      isDeleting ? null : () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Vazgeç',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color:
                          isDeleting ? Colors.grey[700] : Colors.grey[500],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: (isConfirmed && !isDeleting)
                      ? () async {
                          setDialogState(() => isDeleting = true);

                          final error = await ref
                              .read(authControllerProvider.notifier)
                              .deleteAccount();

                          if (!mounted) return;

                          // Dialog'u kapat
                          if (ctx.mounted) Navigator.of(ctx).pop();

                          if (error != null) {
                            if (!mounted) return;
                            // ── Hata: SnackBar göster ──
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(error),
                                backgroundColor: const Color(0xFFEF4444),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } else {
                            // ── Başarılı: Splash'e yönlendir ──
                            if (!mounted) return;
                            context.go(AppRoutes.splash);
                          }
                        }
                      : null,
                  child: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFEF4444),
                          ),
                        )
                      : Text(
                          'Hesabı Sil',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            color: isConfirmed
                                ? const Color(0xFFEF4444)
                                : Colors.grey[700],
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      // Dialog kapandığında controller'ı dispose et
      textController.dispose();
    });
  }
}
