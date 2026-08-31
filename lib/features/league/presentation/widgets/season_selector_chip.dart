import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../data/models/league_model.dart';

class SeasonSelectorChip extends StatelessWidget {
  final List<SeasonModel> seasons;
  final int? selectedSeasonNumber;
  final ValueChanged<int?> onChanged;

  const SeasonSelectorChip({
    super.key,
    required this.seasons,
    required this.selectedSeasonNumber,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: selectedSeasonNumber,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 16),
          dropdownColor: AppColors.surfaceHighest,
          isDense: true,
          style: AppTextStyles.inter13w600.copyWith(color: Colors.white),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Tüm Sezonlar'),
            ),
            ...seasons.map((season) {
              return DropdownMenuItem<int?>(
                value: season.seasonNumber,
                child: Text('Sezon ${season.seasonNumber}'),
              );
            }),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
