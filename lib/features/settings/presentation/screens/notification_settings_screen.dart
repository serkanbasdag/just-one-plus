// ─────────────────────────────────────────────────────
// Just One+ — Bildirim Ayarları Ekranı
// Minimalist: 2 master toggle (Push + Oyunlaştırma)
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/network/supabase_client_provider.dart';
import '../../data/models/notification_preferences_model.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  NotificationPreferencesModel _prefs = const NotificationPreferencesModel();
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final client = ref.read(supabaseClientProvider);
      final response =
          await client.rpc('get_or_create_notification_preferences');

      if (response != null && response is Map<String, dynamic>) {
        setState(() {
          _prefs = NotificationPreferencesModel.fromJson(response);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('❌ Bildirim tercihleri yüklenemedi: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _savePreferences(NotificationPreferencesModel newPrefs) async {
    // Optimistic UI
    setState(() {
      _prefs = newPrefs;
      _isSaving = true;
    });

    try {
      final client = ref.read(supabaseClientProvider);
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      await client.from('user_notification_preferences').upsert(
        {
          'user_id': userId,
          ...newPrefs.toJson(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'user_id',
      );
    } catch (e) {
      debugPrint('❌ Bildirim tercihleri kaydedilemedi: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ayarlar kaydedilemedi')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Bildirim Ayarları',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppColors.primary,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // ── Açıklama ──
                Text(
                  'Bildirimlerin nasıl ulaşacağını buradan yönetebilirsin.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.onBackgroundSubtle,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                // ── Toggle 1: Push Bildirimleri (Master Switch) ──
                _buildToggleTile(
                  title: 'Push Bildirimleri',
                  subtitle: 'Uygulama kapalıyken de bildirim al',
                  icon: Icons.notifications_active_rounded,
                  value: _prefs.pushEnabled,
                  onChanged: (val) {
                    _savePreferences(_prefs.copyWith(pushEnabled: val));
                  },
                ),
                const SizedBox(height: 12),

                // ── Toggle 2: Topluluk ve Lig Bildirimleri (In-App) ──
                _buildToggleTile(
                  title: 'Topluluk ve Lig Bildirimleri',
                  subtitle:
                      'Lig hareketleri, rozet kazanımları ve rakip uyarıları',
                  icon: Icons.emoji_events_rounded,
                  value: _prefs.inAppGamificationEnabled,
                  onChanged: (val) {
                    _savePreferences(
                      _prefs.copyWith(inAppGamificationEnabled: val),
                    );
                  },
                ),

                if (_isSaving)
                  const Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: LinearProgressIndicator(
                      minHeight: 1,
                      color: AppColors.primary,
                      backgroundColor: AppColors.surfaceHigh,
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildToggleTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.onBackgroundSubtle, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.onBackgroundMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CupertinoSwitch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: Colors.white,
            thumbColor: value ? Colors.black : Colors.grey[600],
            inactiveTrackColor: const Color(0xFF2A2A2A),
          ),
        ],
      ),
    );
  }
}
