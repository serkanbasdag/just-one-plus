import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/repositories/league_repository.dart';

class LeagueInfoSheet extends ConsumerWidget {
  const LeagueInfoSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(leagueStatusProvider);

    // promoteTop / relegateBottom değerlerini dinamik olarak al
    final promoteTop = statusAsync.valueOrNull?.league?.promoteTop ?? 0;
    final relegateBottom = statusAsync.valueOrNull?.league?.relegateBottom ?? 0;

    // Terfi ve Düşme açıklamasını dinamik oluştur
    final terfiBolumu = _buildPromotionText(promoteTop, relegateBottom);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 20),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          
          Text(
            'Lig Sistemi Nedir?',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              children: [
                _buildSection(
                  'Ligler',
                  'En alttan en üste doğru 4 lig bulunur: Momentum, Katalizör, Elit ve Zirve. Haftalık sıralaman bulunduğun lig içinde belirlenir.',
                  Icons.shield_outlined,
                ),
                _buildSection(
                  'Terfi ve Düşme',
                  terfiBolumu,
                  Icons.swap_vert_rounded,
                ),
                _buildSection(
                  'Puanlama',
                  'Antrenman ve sayaç oturumları, günlük su hedefini tamamlama, vücut ölçümü girişi ve aktif antrenman serileri (streak) üzerinden puan kazanırsın. Süre, yoğunluk ve toplam hacim gibi faktörler puanını doğrudan etkiler.',
                  Icons.star_outline_rounded,
                ),
                _buildSection(
                  'Hareketsizlik Cezası',
                  '7 günden fazla puan kazanmadan beklersen, mevcut puanın üzerinden günlük %2 çürüme (decay) cezası uygulanır. Aktif kaldığın sürece bu ceza devreye girmez.',
                  Icons.trending_down_rounded,
                ),
                _buildSection(
                  'Sezonlar',
                  'Her sezon 12 hafta sürer. Sezon sonunda Zirve ligini birinci bitiren kullanıcılar kalıcı "Sezon Şampiyonu" rozeti kazanır. Ardından puanlar sıfırlanır ve yeni sezona herkes yerleştirme aşamasından başlar.',
                  Icons.calendar_today_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Terfi / düşme metnini dinamik olarak oluşturur.
  /// promoteTop veya relegateBottom 0 ise ilgili kısmı göstermez.
  String _buildPromotionText(int promoteTop, int relegateBottom) {
    final parts = <String>[];

    if (promoteTop > 0) {
      parts.add('Bulunduğun ligden her hafta en az 100 puan toplayarak ilk $promoteTop sıraya giren sporcular bir üst lige terfi eder.');
    } else {
      parts.add('Bulunduğun lig en üst lig olduğu için terfi bulunmaz.');
    }

    if (relegateBottom > 0) {
      parts.add('Son $relegateBottom kişi bir alt lige düşer.');
    } else {
      parts.add('Bulunduğun lig en alt lig olduğu için düşme bulunmaz.');
    }

    parts.add('Arada kalan kullanıcılar liglerinde kalır.');

    return parts.join(' ');
  }

  Widget _buildSection(String title, String content, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.onBackgroundSubtle,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
