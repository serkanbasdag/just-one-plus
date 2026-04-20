// ─────────────────────────────────────────────────────
// Just One+ — Hesap Gizliliği Ekranı
// Switch ile gizli hesap modu + isim maskeleme helper.
// DB-Ready: İleride Supabase user metadata'da saklanacak.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ═══════════════════════════════════════════════════
// İSİM MASKELEME HELPER FONKSİYONU
// ═══════════════════════════════════════════════════

/// Kullanıcı adını gizlilik moduna göre maskeler.
///
/// Her bir kelimeyi alır, ilk harfi bırakıp gerisini '*' ile değiştirir.
/// Örnek: "Serkan Başdağ" → "S***** B*****"
/// Örnek: "Ali"           → "A**"
/// Örnek: "Ayşe Gül Yılmaz" → "A*** G** Y*****"
///
/// İleride Supabase RPC veya edge function'da da
/// aynı mantık kullanılacak (server-side maskeleme).
String maskName(String fullName) {
  if (fullName.trim().isEmpty) return '';

  return fullName.split(' ').map((word) {
    if (word.isEmpty) return '';
    if (word.length == 1) return word;
    return '${word[0]}${'*' * (word.length - 1)}';
  }).join(' ');
}

/// Hesap gizliliği ekranı — SwitchListTile ile gizli hesap modu.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  // DB-Ready: İleride Supabase user_metadata / settings tablosundan okunacak.
  bool _isPrivateAccount = false;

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
                  _buildPrivacySwitch(),
                  const SizedBox(height: 16),
                  _buildExplanation(),
                  const SizedBox(height: 32),
                  if (_isPrivateAccount) _buildPreviewCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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
            'Hesap Gizliliği',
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

  /// Gizli hesap switch widget'ı.
  Widget _buildPrivacySwitch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _isPrivateAccount
              ? const Color(0xFF00E5FF).withOpacity(0.3)
              : Colors.grey[800]!,
        ),
      ),
      child: SwitchListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        secondary: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _isPrivateAccount
                ? const Color(0xFF00E5FF).withOpacity(0.12)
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
        onChanged: (value) {
          setState(() {
            _isPrivateAccount = value;
          });
          // TODO: Supabase'e kaydet
          // ref.read(userSettingsProvider.notifier).setPrivacy(value);
        },
        activeColor: const Color(0xFF00E5FF),
        inactiveTrackColor: Colors.grey[800],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  /// Açıklama metni.
  Widget _buildExplanation() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900]?.withOpacity(0.5),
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
    const exampleName = 'Serkan Başdağ';
    final masked = maskName(exampleName);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _isPrivateAccount ? 1.0 : 0.0,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF00E5FF).withOpacity(0.08),
              Colors.grey[900]!,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF00E5FF).withOpacity(0.15),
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
                    color: const Color(0xFF00E5FF).withOpacity(0.15),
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
                    color: const Color(0xFF00E5FF).withOpacity(0.15),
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
}
