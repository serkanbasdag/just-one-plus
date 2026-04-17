// ─────────────────────────────────────────────────────
// Just One+ — Üyelik Bilgilerim Ekranı
// Premium dark mode, Accordion yapı, DB-Ready mimari.
// Inline-edit modu: Düzenle/Kaydet toggle.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/membership_service.dart';

class MembershipScreen extends ConsumerStatefulWidget {
  const MembershipScreen({super.key});

  @override
  ConsumerState<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends ConsumerState<MembershipScreen> {
  // ── Inline-Edit State ──
  bool _isEditingPersonal = false;
  bool _isEditingContact = false;

  // ── Kişisel Bilgiler Controller'ları ──
  late TextEditingController _nameController;
  late TextEditingController _birthDateController;
  late TextEditingController _genderController;

  // ── İletişim Bilgileri Controller'ları ──
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  bool _controllersInitialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _birthDateController = TextEditingController();
    _genderController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();

    Future.microtask(() {
      ref.read(membershipControllerProvider.notifier).loadDetails();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _genderController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  /// Controller'ları veri yüklendiğinde doldurur (sadece bir kez).
  void _initControllersFromDetails(MembershipDetails details) {
    if (_controllersInitialized) return;
    _nameController.text = details.fullName;
    _birthDateController.text =
        DateFormat('dd.MM.yyyy').format(details.birthDate);
    _genderController.text = details.gender;
    _phoneController.text = details.phone;
    _emailController.text = details.email;
    _controllersInitialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final membershipState = ref.watch(membershipControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
        ),
        title: Text(
          'Üyelik Bilgilerim',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBody(membershipState),
    );
  }

  // ═══════════════════════════════════════════════════
  // BODY — Loading / Error / Content
  // ═══════════════════════════════════════════════════

  Widget _buildBody(MembershipState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.error, size: 48),
            const SizedBox(height: 12),
            Text(
              state.errorMessage!,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                ref
                    .read(membershipControllerProvider.notifier)
                    .loadDetails();
              },
              child: Text(
                'Tekrar Dene',
                style: GoogleFonts.inter(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final details = state.details!;
    _initControllersFromDetails(details);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatusCard(details),
          const SizedBox(height: 24),
          _buildPersonalInfoAccordion(details),
          const SizedBox(height: 10),
          _buildContactAccordion(details),
          const SizedBox(height: 10),
          _buildFinanceAccordion(),
          const SizedBox(height: 32),
          _buildDangerZone(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STATUS CARD — Ana üyelik bilgi kartı
  // ═══════════════════════════════════════════════════

  Widget _buildStatusCard(MembershipDetails details) {
    final dateFormat = DateFormat('dd MMMM yyyy', 'tr');
    final remainingDays = details.remainingDays;
    final progress = details.progressRatio;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // ── Üst Satır: Üyelik tipi + Durum ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  details.membershipType,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: details.isActive
                          ? const Color(0xFF4CAF50)
                          : AppColors.error,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    details.isActive ? 'Aktif' : 'Pasif',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: details.isActive
                          ? const Color(0xFF4CAF50)
                          : AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Orta Satır: Kalan gün + Progress ──
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '$remainingDays GÜN KALDI',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey[800],
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
            ),
          ),
          const SizedBox(height: 16),

          // ── Alt Satır: Bitiş tarihi + ID kopyalama ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bitiş: ${dateFormat.format(details.endDate)}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[500],
                ),
              ),
              GestureDetector(
                onTap: () => _copyIdToClipboard(details.memberId),
                child: Row(
                  children: [
                    Text(
                      'ID: ${details.memberId}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[500],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: Colors.grey[600],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _copyIdToClipboard(String id) {
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white70, size: 18),
            const SizedBox(width: 10),
            Text(
              'ID Kopyalandı',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 2),
        elevation: 0,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ACCORDION 1 — Kişisel Bilgiler (Inline-Edit)
  // ═══════════════════════════════════════════════════

  Widget _buildPersonalInfoAccordion(MembershipDetails details) {
    final dateFormat = DateFormat('dd.MM.yyyy');

    return _buildAccordionContainer(
      title: 'Kişisel Bilgiler',
      icon: Icons.person_outline_rounded,
      children: [
        if (_isEditingPersonal) ...[
          // ── EDIT MODE ──
          _buildEditField('Ad Soyad', _nameController),
          _buildEditField('Doğum Tarihi', _birthDateController),
          _buildEditField('Cinsiyet', _genderController),
        ] else ...[
          // ── READ MODE ──
          _buildInfoRow('Ad Soyad', details.fullName),
          _buildInfoRow(
              'Doğum Tarihi', dateFormat.format(details.birthDate)),
          _buildInfoRow('Cinsiyet', details.gender),
        ],
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: _isEditingPersonal
              ? _buildActionButton(
                  label: 'Kaydet',
                  icon: Icons.check_rounded,
                  isGreen: true,
                  onTap: () async {
                    final success = await ref
                        .read(membershipControllerProvider.notifier)
                        .updatePersonalInfo();
                    if (mounted) {
                      setState(() => _isEditingPersonal = false);
                      _showResultSnackBar(
                        success
                            ? 'Kişisel bilgiler güncellendi'
                            : 'Hata oluştu',
                        success,
                      );
                    }
                  },
                )
              : _buildActionButton(
                  label: 'Düzenle',
                  icon: Icons.edit_outlined,
                  onTap: () {
                    setState(() => _isEditingPersonal = true);
                  },
                ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ACCORDION 2 — İletişim ve Bildirimler (Inline-Edit)
  // ═══════════════════════════════════════════════════

  Widget _buildContactAccordion(MembershipDetails details) {
    return _buildAccordionContainer(
      title: 'İletişim ve Bildirimler',
      icon: Icons.notifications_outlined,
      children: [
        if (_isEditingContact) ...[
          // ── EDIT MODE ──
          _buildEditField('Telefon', _phoneController),
          _buildEditField('E-posta', _emailController),
        ] else ...[
          // ── READ MODE ──
          _buildInfoRow('Telefon', details.phone),
          _buildInfoRow('E-posta', details.email),
        ],
        const SizedBox(height: 8),
        Divider(color: Colors.grey[800], height: 1),
        const SizedBox(height: 8),

        // Switch'ler — düzenleme modunda değilken disabled
        _buildSwitchRow(
          'Arama Bildirimleri',
          details.callNotifications,
          _isEditingContact
              ? (val) => ref
                  .read(membershipControllerProvider.notifier)
                  .toggleNotification('call', val)
              : null,
        ),
        _buildSwitchRow(
          'SMS Bildirimleri',
          details.smsNotifications,
          _isEditingContact
              ? (val) => ref
                  .read(membershipControllerProvider.notifier)
                  .toggleNotification('sms', val)
              : null,
        ),
        _buildSwitchRow(
          'E-posta Bildirimleri',
          details.emailNotifications,
          _isEditingContact
              ? (val) => ref
                  .read(membershipControllerProvider.notifier)
                  .toggleNotification('email', val)
              : null,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: _isEditingContact
              ? _buildActionButton(
                  label: 'Kaydet',
                  icon: Icons.check_rounded,
                  isGreen: true,
                  onTap: () async {
                    final success = await ref
                        .read(membershipControllerProvider.notifier)
                        .updateContactInfo();
                    if (mounted) {
                      setState(() => _isEditingContact = false);
                      _showResultSnackBar(
                        success
                            ? 'Bildirim tercihleri güncellendi'
                            : 'Hata oluştu',
                        success,
                      );
                    }
                  },
                )
              : _buildActionButton(
                  label: 'Düzenle',
                  icon: Icons.edit_outlined,
                  onTap: () {
                    setState(() => _isEditingContact = true);
                  },
                ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ACCORDION 3 — Finans ve Sözleşmeler
  // ═══════════════════════════════════════════════════

  Widget _buildFinanceAccordion() {
    return _buildAccordionContainer(
      title: 'Finans ve Sözleşmeler',
      icon: Icons.receipt_long_outlined,
      children: [
        _buildNavigationRow(
          icon: Icons.payment_rounded,
          title: 'Ödeme Geçmişi',
          onTap: () {
            // TODO: Ödeme geçmişi sayfasına yönlendir
          },
        ),
        Divider(color: Colors.grey[800], height: 1),
        _buildNavigationRow(
          icon: Icons.description_outlined,
          title: 'Form ve Sözleşmeler',
          onTap: () {
            // TODO: Sözleşmeler sayfasına yönlendir
          },
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // DANGER ZONE — Üyelik İptal
  // ═══════════════════════════════════════════════════

  Widget _buildDangerZone() {
    return GestureDetector(
      onTap: _showDeleteConfirmation,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.error.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            'DİJİTAL ÜYELİĞİ İPTAL ET VE HESABI SİL',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.error,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Emin misin?',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Dijital üyeliğini iptal edersen Just One Plus uygulamasını '
          'kullanamayacaksın. Tüm kişisel profillerin ve antrenman '
          'verilerin kalıcı olarak silinecektir.\n\n'
          'Devam etmek istediğine emin misin?',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Colors.grey[400],
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Vazgeç',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final success = await ref
                  .read(membershipControllerProvider.notifier)
                  .deleteMembership();
              if (mounted) {
                _showResultSnackBar(
                  success
                      ? 'Üyelik iptal edildi'
                      : 'İptal işlemi sırasında hata oluştu',
                  success,
                );
              }
            },
            child: Text(
              'Evet, İptal Et',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ORTAK YARDIMCI WIDGET'LAR
  // ═══════════════════════════════════════════════════

  /// Accordion container — ExpansionTile wrapper.
  Widget _buildAccordionContainer({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: Colors.white70),
          ),
          title: Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          iconColor: Colors.grey[600],
          collapsedIconColor: Colors.grey[600],
          children: children,
        ),
      ),
    );
  }

  /// Bilgi satırı — Okunabilir mod (Etiket: Değer).
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }

  /// Düzenlenebilir alan — Edit modu TextField.
  Widget _buildEditField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white.withOpacity(0.9),
        ),
        cursorColor: const Color(0xFF4CAF50),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey[500],
          ),
          filled: true,
          fillColor: Colors.grey[850] ?? const Color(0xFF252525),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: Colors.grey[700]!,
              width: 0.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(
              color: Color(0xFF4CAF50),
              width: 1.0,
            ),
          ),
        ),
      ),
    );
  }

  /// Switch toggle satırı — `onChanged` null ise disabled görünür.
  Widget _buildSwitchRow(
      String label, bool value, ValueChanged<bool>? onChanged) {
    final isDisabled = onChanged == null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDisabled ? Colors.grey[600] : Colors.grey[400],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF4CAF50),
            activeTrackColor: const Color(0xFF4CAF50).withOpacity(0.35),
            inactiveThumbColor: Colors.grey[600],
            inactiveTrackColor: Colors.grey[800],
          ),
        ],
      ),
    );
  }

  /// Navigasyon satırı — tıklanabilir ListTile benzeri.
  Widget _buildNavigationRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.white70),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: Colors.grey[600],
            ),
          ],
        ),
      ),
    );
  }

  /// Aksiyon butonu — Düzenle/Kaydet toggle.
  /// [isGreen] true ise yeşil arka plan (Kaydet modu).
  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool isGreen = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isGreen
              ? const Color(0xFF4CAF50).withOpacity(0.15)
              : Colors.grey[800],
          borderRadius: BorderRadius.circular(10),
          border: isGreen
              ? Border.all(
                  color: const Color(0xFF4CAF50).withOpacity(0.4),
                  width: 0.5,
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isGreen ? const Color(0xFF4CAF50) : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isGreen
                    ? const Color(0xFF4CAF50)
                    : Colors.white.withOpacity(0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sonuç bildirimi.
  void _showResultSnackBar(String message, bool isSuccess) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess
                  ? Icons.check_circle_rounded
                  : Icons.error_outline_rounded,
              color: isSuccess ? const Color(0xFF4CAF50) : AppColors.error,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 2),
        elevation: 0,
      ),
    );
  }
}
