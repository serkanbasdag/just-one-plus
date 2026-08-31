// ─────────────────────────────────────────────────────
// Just One+ — Üyelik Bilgilerim Ekranı
// Premium dark mode, Accordion yapı, DB-Ready mimari.
// Strict Focus Mode: Edit sırasında diğer kartlar kilitlenir.
// Dirty State: Değişiklik yoksa Kaydet disabled kalır.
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

  /// Herhangi bir edit modunda mıyız?
  bool get _isEditingAny => _isEditingPersonal || _isEditingContact;

  // ── Dirty State (değişiklik var mı?) ──
  bool _isPersonalDirty = false;
  bool _isContactDirty = false;

  // ── Orijinal veriler (Dirty karşılaştırma için) ──
  String _originalName = '';
  String _originalBirthDate = '';
  String _originalGender = '';
  String _originalPhone = '';
  String _originalEmail = '';
  bool _originalCallNotif = true;
  bool _originalSmsNotif = true;
  bool _originalEmailNotif = false;

  // ── Kişisel Bilgiler Controller'ları ──
  late TextEditingController _nameController;
  late TextEditingController _birthDateController;
  late TextEditingController _genderController;

  // ── İletişim Bilgileri Controller'ları ──
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  // ── Expansion State (Controller yerine boolean + forceKey) ──
  bool _personalExpanded = false;
  bool _contactExpanded = false;
  int _personalForceKey = 0;
  int _contactForceKey = 0;

  // ── Scroll Controller ──
  final _scrollController = ScrollController();

  // ── Focus kart GlobalKey'leri (auto-scroll hedefleri) ──
  final _personalKey = GlobalKey();
  final _contactKey = GlobalKey();

  bool _controllersInitialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _birthDateController = TextEditingController();
    _genderController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();

    // Dirty state listener'ları
    _nameController.addListener(_checkPersonalDirty);
    _birthDateController.addListener(_checkPersonalDirty);
    _genderController.addListener(_checkPersonalDirty);
    _phoneController.addListener(_checkContactDirty);
    _emailController.addListener(_checkContactDirty);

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
    _scrollController.dispose();
    super.dispose();
  }

  /// Controller'ları veri yüklendiğinde doldurur (sadece bir kez).
  void _initControllersFromDetails(MembershipDetails details) {
    if (_controllersInitialized) return;
    final dateFormat = DateFormat('dd.MM.yyyy');

    _nameController.text = details.fullName;
    _birthDateController.text = dateFormat.format(details.birthDate);
    _genderController.text = details.gender;
    _phoneController.text = details.phone;
    _emailController.text = details.email;

    _originalName = details.fullName;
    _originalBirthDate = dateFormat.format(details.birthDate);
    _originalGender = details.gender;
    _originalPhone = details.phone;
    _originalEmail = details.email;
    _originalCallNotif = details.callNotifications;
    _originalSmsNotif = details.smsNotifications;
    _originalEmailNotif = details.emailNotifications;

    _controllersInitialized = true;
  }

  // ═══════════════════════════════════════════════════
  // DIRTY STATE CHECKER'LAR
  // ═══════════════════════════════════════════════════

  void _checkPersonalDirty() {
    final dirty = _nameController.text != _originalName ||
        _birthDateController.text != _originalBirthDate ||
        _genderController.text != _originalGender;
    if (dirty != _isPersonalDirty) {
      setState(() => _isPersonalDirty = dirty);
    }
  }

  void _checkContactDirty() {
    _updateContactDirty();
  }

  void _updateContactDirty() {
    final details = ref.read(membershipControllerProvider).details;
    if (details == null) return;

    final dirty = _phoneController.text != _originalPhone ||
        _emailController.text != _originalEmail ||
        details.callNotifications != _originalCallNotif ||
        details.smsNotifications != _originalSmsNotif ||
        details.emailNotifications != _originalEmailNotif;
    if (dirty != _isContactDirty) {
      setState(() => _isContactDirty = dirty);
    }
  }

  // ═══════════════════════════════════════════════════
  // İPTAL (CANCEL) AKSİYONLARI
  // ═══════════════════════════════════════════════════

  void _cancelPersonalEdit() {
    _nameController.text = _originalName;
    _birthDateController.text = _originalBirthDate;
    _genderController.text = _originalGender;
    FocusScope.of(context).unfocus();
    setState(() {
      _isEditingPersonal = false;
      _isPersonalDirty = false;
    });
  }

  void _cancelContactEdit() {
    _phoneController.text = _originalPhone;
    _emailController.text = _originalEmail;
    final notifier = ref.read(membershipControllerProvider.notifier);
    notifier.toggleNotification('call', _originalCallNotif);
    notifier.toggleNotification('sms', _originalSmsNotif);
    notifier.toggleNotification('email', _originalEmailNotif);
    FocusScope.of(context).unfocus();
    setState(() {
      _isEditingContact = false;
      _isContactDirty = false;
    });
  }

  // ═══════════════════════════════════════════════════
  // ACCORDION OTOMATİK KAPANMA (güvenli try-catch)
  // ═══════════════════════════════════════════════════

  void _collapseOthersExcept(String keepOpen) {
    setState(() {
      if (keepOpen != 'personal' && _personalExpanded) {
        _personalExpanded = false;
        _personalForceKey++;
      }
      if (keepOpen != 'contact' && _contactExpanded) {
        _contactExpanded = false;
        _contactForceKey++;
      }
    });
  }

  // ═══════════════════════════════════════════════════
  // AUTO-SCROLL
  // ═══════════════════════════════════════════════════

  void _scrollToWidget(GlobalKey key) {
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final ctx = key.currentContext;
      if (ctx != null) {
        if (!ctx.mounted) return;
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
    });
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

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

    // Klavye açıkken alt padding — butonlar ezilmesin
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 8, 20, 40 + bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Status Card ──
          _wrapFocus(
            activeWhen: !_isEditingAny,
            child: _buildStatusCard(details),
          ),
          const SizedBox(height: 24),

          // ── Accordion 1: Kişisel Bilgiler ──
          _wrapFocus(
            activeWhen: !_isEditingContact,
            child: _buildPersonalInfoAccordion(details),
          ),
          const SizedBox(height: 10),

          // ── Accordion 2: İletişim ve Bildirimler ──
          _wrapFocus(
            activeWhen: !_isEditingPersonal,
            child: _buildContactAccordion(details),
          ),

        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STRICT FOCUS WRAPPER — Opacity + IgnorePointer
  // ═══════════════════════════════════════════════════

  Widget _wrapFocus({
    required bool activeWhen,
    required Widget child,
  }) {
    if (!_isEditingAny) return child;

    return IgnorePointer(
      ignoring: !activeWhen,
      child: AnimatedOpacity(
        opacity: activeWhen ? 1.0 : 0.35,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        child: child,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STATUS CARD
  // ═══════════════════════════════════════════════════

  Widget _buildStatusCard(MembershipDetails details) {
    final dateFormat = DateFormat('dd MMMM yyyy', 'tr');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // ── Üst Satır: Üyelik Türü + Aktif/Pasif ──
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

          // ── Dijital Üyelik: Gün/Bar/Bitiş GİZLENİR ──
          // ── Kulüp Üyelik: Gün + Bar + Bitiş GÖRÜNÜR ──
          if (!details.isDigital) ...[
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${details.remainingDays} GÜN KALDI',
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
                value: details.progressRatio,
                minHeight: 8,
                backgroundColor: Colors.grey[800],
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
              ),
            ),
            const SizedBox(height: 16),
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
                _buildMemberIdChip(details.memberId),
              ],
            ),
          ] else ...[
            // Dijital üyelikte sadece üye ID göster
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sınırsız Erişim',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                _buildMemberIdChip(details.memberId),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Üye ID chip — tıklanınca panoya kopyalar.
  Widget _buildMemberIdChip(String memberId) {
    return GestureDetector(
      onTap: () => _copyIdToClipboard(memberId),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'ID: $memberId',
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
  // ACCORDION 1 — Kişisel Bilgiler (Strict Focus)
  // ═══════════════════════════════════════════════════

  Widget _buildPersonalInfoAccordion(MembershipDetails details) {
    final dateFormat = DateFormat('dd.MM.yyyy');

    return Container(
      key: _personalKey,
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
          key: ValueKey('personal_$_personalForceKey'),
          initiallyExpanded: _personalExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          // Edit modundayken kapanmasını engelle
          onExpansionChanged: (expanded) {
            if (_isEditingPersonal && !expanded) return;
            setState(() => _personalExpanded = expanded);
          },
          // Edit modundayken ok ikonunu gizle
          trailing: _isEditingPersonal
              ? const SizedBox.shrink()
              : Icon(Icons.expand_more, color: Colors.grey[600]),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person_outline_rounded,
                size: 18, color: Colors.white70),
          ),
          title: Text(
            'Kişisel Bilgiler',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          iconColor: Colors.grey[600],
          collapsedIconColor: Colors.grey[600],
          children: [
            if (_isEditingPersonal) ...[
              _buildEditField('Ad Soyad', _nameController),
              _buildDatePickerField('Doğum Tarihi', _birthDateController),
              _buildGenderDropdown(),
              const SizedBox(height: 16),
            ] else ...[
              _buildInfoRow('Ad Soyad', details.fullName),
              _buildInfoRow(
                  'Doğum Tarihi', dateFormat.format(details.birthDate)),
              _buildInfoRow('Cinsiyet', details.gender),
            ],
            const SizedBox(height: 4),
            _buildFormActions(
              isEditing: _isEditingPersonal,
              isDirty: _isPersonalDirty,
              onEdit: () {
                _collapseOthersExcept('personal');
                setState(() {
                  _personalExpanded = true;
                  _personalForceKey++;
                  _isEditingPersonal = true;
                });
                _scrollToWidget(_personalKey);
              },
              onCancel: _cancelPersonalEdit,
              onSave: () async {
                // Doğum tarihini parse et (dd.MM.yyyy → DateTime)
                DateTime? parsedDate;
                try {
                  parsedDate = DateFormat('dd.MM.yyyy')
                      .parseStrict(_birthDateController.text);
                } catch (_) {
                  _showResultSnackBar(
                    'Geçersiz tarih formatı (gg.aa.yyyy)',
                    false,
                  );
                  return;
                }

                final success = await ref
                    .read(membershipControllerProvider.notifier)
                    .updatePersonalInfo(
                      fullName: _nameController.text,
                      birthDate: parsedDate,
                      gender: _genderController.text,
                    );
                if (!mounted) return;

                if (success) {
                  setState(() {
                    _isEditingPersonal = false;
                    _isPersonalDirty = false;
                    _originalName = _nameController.text;
                    _originalBirthDate = _birthDateController.text;
                    _originalGender = _genderController.text;
                  });
                  FocusScope.of(context).unfocus();
                }
                _showResultSnackBar(
                  success
                      ? 'Kişisel bilgiler güncellendi'
                      : 'Güncelleme sırasında hata oluştu',
                  success,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ACCORDION 2 — İletişim ve Bildirimler (Strict Focus)
  // ═══════════════════════════════════════════════════

  Widget _buildContactAccordion(MembershipDetails details) {
    return Container(
      key: _contactKey,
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
          key: ValueKey('contact_$_contactForceKey'),
          initiallyExpanded: _contactExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          onExpansionChanged: (expanded) {
            if (_isEditingContact && !expanded) return;
            setState(() => _contactExpanded = expanded);
          },
          trailing: _isEditingContact
              ? const SizedBox.shrink()
              : Icon(Icons.expand_more, color: Colors.grey[600]),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.notifications_outlined,
                size: 18, color: Colors.white70),
          ),
          title: Text(
            'İletişim ve Bildirimler',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          iconColor: Colors.grey[600],
          collapsedIconColor: Colors.grey[600],
          children: [
            if (_isEditingContact) ...[
              _buildEditField('Telefon', _phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
              ),
              _buildEditField('E-posta', _emailController,
                  keyboardType: TextInputType.emailAddress),
            ] else ...[
              _buildInfoRow('Telefon', details.phone),
              _buildInfoRow('E-posta', details.email),
            ],
            const SizedBox(height: 8),
            Divider(color: Colors.grey[800], height: 1),
            const SizedBox(height: 8),
            _buildSwitchRow(
              'Arama Bildirimleri',
              details.callNotifications,
              _isEditingContact
                  ? (val) {
                      ref
                          .read(membershipControllerProvider.notifier)
                          .toggleNotification('call', val);
                      _updateContactDirty();
                    }
                  : null,
            ),
            _buildSwitchRow(
              'SMS Bildirimleri',
              details.smsNotifications,
              _isEditingContact
                  ? (val) {
                      ref
                          .read(membershipControllerProvider.notifier)
                          .toggleNotification('sms', val);
                      _updateContactDirty();
                    }
                  : null,
            ),
            _buildSwitchRow(
              'E-posta Bildirimleri',
              details.emailNotifications,
              _isEditingContact
                  ? (val) {
                      ref
                          .read(membershipControllerProvider.notifier)
                          .toggleNotification('email', val);
                      _updateContactDirty();
                    }
                  : null,
            ),
            const SizedBox(height: 12),
            _buildFormActions(
              isEditing: _isEditingContact,
              isDirty: _isContactDirty,
              onEdit: () {
                _collapseOthersExcept('contact');
                setState(() {
                  _contactExpanded = true;
                  _contactForceKey++;
                  _isEditingContact = true;
                });
                _scrollToWidget(_contactKey);
              },
              onCancel: _cancelContactEdit,
              onSave: () async {
                // Telefon numarası validasyonu
                final phone = _phoneController.text.trim();
                if (phone.isNotEmpty && phone.length < 10) {
                  _showResultSnackBar(
                    'Telefon numarası en az 10 haneli olmalıdır',
                    false,
                  );
                  return;
                }
                final result = await ref
                    .read(membershipControllerProvider.notifier)
                    .updateContactInfo(
                      phone: _phoneController.text,
                      email: _emailController.text,
                    );
                if (!mounted) return;

                if (result.success) {
                  final details =
                      ref.read(membershipControllerProvider).details;
                  setState(() {
                    _isEditingContact = false;
                    _isContactDirty = false;
                    _originalPhone = _phoneController.text;
                    _originalEmail = _emailController.text;
                    if (details != null) {
                      _originalCallNotif = details.callNotifications;
                      _originalSmsNotif = details.smsNotifications;
                      _originalEmailNotif = details.emailNotifications;
                    }
                  });
                  FocusScope.of(context).unfocus();
                }
                _showResultSnackBar(
                  result.success
                      ? (result.emailChanged
                          ? 'Profil güncellendi. E-posta adresinizi '
                            'değiştirdiyseniz, lütfen yeni adresinize '
                            'gelen onay bağlantısına tıklayın.'
                          : 'İletişim bilgileri güncellendi')
                      : 'Güncelleme sırasında hata oluştu',
                  result.success,
                );
              },
            ),
          ],
        ),
      ),
    );
  }





  // ═══════════════════════════════════════════════════
  // FORM AKSİYON BUTONLARI — İptal / Düzenle / Kaydet
  // ═══════════════════════════════════════════════════

  Widget _buildFormActions({
    required bool isEditing,
    required bool isDirty,
    required VoidCallback onEdit,
    required VoidCallback onCancel,
    required VoidCallback onSave,
  }) {
    if (!isEditing) {
      return Align(
        alignment: Alignment.centerRight,
        child: _buildActionButton(
          label: 'Düzenle',
          icon: Icons.edit_outlined,
          onTap: onEdit,
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // ── İptal Butonu ──
        GestureDetector(
          onTap: onCancel,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey[700]!, width: 0.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.close_rounded,
                    size: 16, color: Colors.grey[400]),
                const SizedBox(width: 5),
                Text(
                  'İptal',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[400],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),

        // ── Kaydet Butonu (Dirty → aktif, clean → disabled) ──
        GestureDetector(
          onTap: isDirty ? onSave : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDirty
                  ? const Color(0xFF4CAF50).withValues(alpha: 0.15)
                  : Colors.grey[800]?.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDirty
                    ? const Color(0xFF4CAF50).withValues(alpha: 0.4)
                    : Colors.grey[700]!.withValues(alpha: 0.3),
                width: 0.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: isDirty
                      ? const Color(0xFF4CAF50)
                      : Colors.grey[600],
                ),
                const SizedBox(width: 5),
                Text(
                  'Kaydet',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDirty
                        ? const Color(0xFF4CAF50)
                        : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ORTAK YARDIMCI WIDGET'LAR
  // ═══════════════════════════════════════════════════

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
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  /// Doğum Tarihi alanı — readOnly TextField + showDatePicker.
  Widget _buildDatePickerField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        readOnly: true,
        onTap: () async {
          // Mevcut değeri parse etmeye çalış
          DateTime initialDate;
          try {
            initialDate = DateFormat('dd.MM.yyyy').parseStrict(controller.text);
          } catch (_) {
            initialDate = DateTime(2000, 1, 1);
          }

          final picked = await showDatePicker(
            context: context,
            initialDate: initialDate,
            firstDate: DateTime(1940),
            lastDate: DateTime.now(),
            locale: const Locale('tr', 'TR'),
            builder: (context, child) {
              return Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: Color(0xFF4CAF50),
                    onPrimary: Colors.white,
                    surface: Color(0xFF1E1E1E),
                    onSurface: Colors.white,
                  ),
                  dialogTheme: const DialogThemeData(
                    backgroundColor: Color(0xFF1E1E1E),
                  ),
                ),
                child: child!,
              );
            },
          );

          if (picked != null) {
            controller.text = DateFormat('dd.MM.yyyy').format(picked);
          }
        },
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.9),
        ),
        cursorColor: const Color(0xFF4CAF50),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey[500],
          ),
          suffixIcon: Icon(Icons.calendar_today_rounded,
              size: 18, color: Colors.grey[500]),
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

  /// Cinsiyet alanı — DropdownButtonFormField.
  /// Değerler: Erkek, Kadın, Belirtmek İstemiyorum
  Widget _buildGenderDropdown() {
    const genderOptions = ['Erkek', 'Kadın', 'Belirtmek İstemiyorum'];

    // Controller'daki mevcut değer geçerli mi?
    final currentValue = genderOptions.contains(_genderController.text)
        ? _genderController.text
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DropdownButtonFormField<String>(
        initialValue: currentValue,
        isExpanded: true,
        dropdownColor: const Color(0xFF252525),
        icon: Icon(Icons.expand_more_rounded, color: Colors.grey[500]),
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.9),
        ),
        decoration: InputDecoration(
          labelText: 'Cinsiyet',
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
        items: genderOptions
            .map((g) => DropdownMenuItem(value: g, child: Text(g)))
            .toList(),
        onChanged: (value) {
          if (value != null) {
            _genderController.text = value;
          }
        },
      ),
    );
  }

  Widget _buildEditField(String label, TextEditingController controller, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white.withValues(alpha: 0.9),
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
            activeThumbColor: const Color(0xFF4CAF50),
            activeTrackColor: const Color(0xFF4CAF50).withValues(alpha: 0.35),
            inactiveThumbColor: Colors.grey[600],
            inactiveTrackColor: Colors.grey[800],
          ),
        ],
      ),
    );
  }


  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white70),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
