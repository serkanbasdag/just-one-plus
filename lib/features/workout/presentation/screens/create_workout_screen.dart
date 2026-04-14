// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Oluşturucu (Workout Builder)
// Egzersiz + Dinlenme karma listesi, ReorderableListView,
// sürükle-bırak sıralama, kopyala/sil aksiyonları.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/exercise_model.dart';
import '../../data/mock_workout_data.dart';
import '../widgets/rest_entry_drawer.dart';

/// Karma liste öğesi — Egzersiz veya Dinlenme.
abstract class WorkoutBuilderItem {
  String get uniqueKey;
}

class ExerciseItem extends WorkoutBuilderItem {
  final ExerciseModel exercise;
  final int sets;
  final String _key;

  ExerciseItem({required this.exercise, this.sets = 3})
      : _key = '${exercise.id}_${DateTime.now().microsecondsSinceEpoch}';

  @override
  String get uniqueKey => _key;
}

class RestItem extends WorkoutBuilderItem {
  final int seconds;
  final String _key;

  RestItem({required this.seconds})
      : _key = 'rest_${DateTime.now().microsecondsSinceEpoch}';

  @override
  String get uniqueKey => _key;
}

class CreateWorkoutScreen extends StatefulWidget {
  const CreateWorkoutScreen({super.key});

  @override
  State<CreateWorkoutScreen> createState() => _CreateWorkoutScreenState();
}

class _CreateWorkoutScreenState extends State<CreateWorkoutScreen> {
  final List<WorkoutBuilderItem> _items = [];
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════
  // AKSİYONLAR
  // ═══════════════════════════════════════════════════

  void _addExercise() {
    _showExercisePickerSheet();
  }

  Future<void> _addRest() async {
    final result = await showRestEntryDrawer(context);
    if (result != null && mounted) {
      setState(() {
        _items.add(RestItem(seconds: result.seconds));
      });
    }
  }

  void _duplicateItem(int index) {
    final item = _items[index];
    setState(() {
      if (item is ExerciseItem) {
        _items.insert(
          index + 1,
          ExerciseItem(exercise: item.exercise, sets: item.sets),
        );
      } else if (item is RestItem) {
        _items.insert(index + 1, RestItem(seconds: item.seconds));
      }
    });
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index));
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
  }

  void _save() {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'En az bir egzersiz veya dinlenme ekleyin.',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: Colors.black,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }
    // İleride Supabase'e kaydedilecek — şimdilik geri dön
    Navigator.of(context).pop(_items);
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ SEÇİCİ SHEET
  // ═══════════════════════════════════════════════════

  void _showExercisePickerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExercisePickerSheet(
        onSelected: (exercise) {
          setState(() {
            _items.add(ExerciseItem(exercise: exercise));
          });
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildActionButtons(),
            const SizedBox(height: 16),
            Expanded(child: _buildItemList()),
          ],
        ),
      ),
      bottomNavigationBar: _buildSaveButton(),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Antrenman Oluştur',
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
  // ÜST AKSİYON BUTONLARI
  // ═══════════════════════════════════════════════════

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // Egzersiz Ekle
          Expanded(
            child: GestureDetector(
              onTap: _addExercise,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.fitness_center_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Egzersiz Ekle',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Dinlenme Ekle
          Expanded(
            child: GestureDetector(
              onTap: _addRest,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.4),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.timer_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Dinlenme Ekle',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SÜRÜKLE-BIRAK LİSTE
  // ═══════════════════════════════════════════════════

  Widget _buildItemList() {
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_circle_outline_rounded,
              size: 64,
              color: AppColors.primary.withOpacity(0.15),
            ),
            const SizedBox(height: 16),
            Text(
              'Egzersiz veya dinlenme ekleyerek\nantrenmanını oluştur',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.primary.withOpacity(0.4),
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: _items.length,
      onReorder: _onReorder,
      proxyDecorator: (child, index, anim) {
        return Material(
          color: Colors.transparent,
          child: Transform.scale(
            scale: 1.03,
            child: child,
          ),
        );
      },
      itemBuilder: (context, index) {
        final item = _items[index];
        return Padding(
          key: ValueKey(item.uniqueKey),
          padding: const EdgeInsets.only(bottom: 10),
          child: item is ExerciseItem
              ? _buildExerciseCard(item, index)
              : _buildRestCard(item as RestItem, index),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseCard(ExerciseItem item, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Sürükle ikonu
          Icon(
            Icons.drag_handle_rounded,
            color: Colors.grey.shade300,
            size: 22,
          ),
          const SizedBox(width: 10),

          // Egzersiz görseli
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: item.exercise.imageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      item.exercise.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.fitness_center_rounded,
                        color: Colors.grey.shade400,
                        size: 20,
                      ),
                    ),
                  )
                : Icon(
                    Icons.fitness_center_rounded,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
          ),
          const SizedBox(width: 12),

          // İsim + Set özeti
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.exercise.name,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.sets} set × 12 tekrar',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),

          // Kopyala
          GestureDetector(
            onTap: () => _duplicateItem(index),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.copy_rounded,
                size: 18,
                color: Colors.grey.shade400,
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Sil
          GestureDetector(
            onTap: () => _removeItem(index),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: Colors.red.shade300,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DİNLENME KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildRestCard(RestItem item, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Sürükle ikonu
          Icon(
            Icons.drag_handle_rounded,
            color: Colors.grey.shade300,
            size: 22,
          ),
          const SizedBox(width: 10),

          // Saat ikonu
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.timer_rounded,
              color: Colors.blue.shade400,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),

          // Süre
          Expanded(
            child: Text(
              '${item.seconds} sn dinlen',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),

          // Kopyala
          GestureDetector(
            onTap: () => _duplicateItem(index),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.copy_rounded,
                size: 18,
                color: Colors.grey.shade400,
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Sil
          GestureDetector(
            onTap: () => _removeItem(index),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: Colors.red.shade300,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // KAYDET BUTONU (Footer)
  // ═══════════════════════════════════════════════════

  Widget _buildSaveButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceHigh,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Text(
              'KAYDET',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// EGZERSİZ SEÇİCİ BOTTOM SHEET
// ═══════════════════════════════════════════════════

class _ExercisePickerSheet extends StatefulWidget {
  final void Function(ExerciseModel exercise) onSelected;

  const _ExercisePickerSheet({required this.onSelected});

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  String _search = '';
  final _controller = TextEditingController();

  List<ExerciseModel> get _filtered {
    if (_search.isEmpty) return MockWorkoutData.exercises;
    return MockWorkoutData.exercises
        .where((e) =>
            e.name.toLowerCase().contains(_search.toLowerCase()) ||
            e.targetMuscle.toLowerCase().contains(_search.toLowerCase()))
        .toList();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Başlık
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Text(
              'Egzersiz Seç',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
          ),

          // Arama
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _controller,
                onChanged: (v) => setState(() => _search = v),
                style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
                decoration: InputDecoration(
                  hintText: 'Egzersiz ara...',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: Colors.grey.shade400,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Liste
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              itemCount: _filtered.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: Colors.grey.shade200,
              ),
              itemBuilder: (context, index) {
                final exercise = _filtered[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.fitness_center_rounded,
                      color: Colors.grey.shade400,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    exercise.name,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  subtitle: Text(
                    '${exercise.targetMuscle} • ${exercise.equipment}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                  trailing: Icon(
                    Icons.add_circle_outline_rounded,
                    color: Colors.grey.shade400,
                    size: 22,
                  ),
                  onTap: () {
                    widget.onSelected(exercise);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
