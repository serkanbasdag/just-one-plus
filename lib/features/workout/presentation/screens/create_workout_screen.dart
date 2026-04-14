// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Oluşturucu (Workout Builder)
// Egzersiz + Dinlenme karma listesi, ReorderableListView,
// sürükle-bırak sıralama, kopyala/sil aksiyonları.
// DRY: Egzersiz seçimi ExerciseLibraryScreen üzerinden yapılır.
// Dirty check + PopScope çıkış onayı.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/exercise_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../widgets/rest_entry_drawer.dart';
import 'exercise_library_screen.dart';

/// Karma liste öğesi — Egzersiz veya Dinlenme.
abstract class WorkoutBuilderItem {
  String get uniqueKey;
}

class ExerciseItem extends WorkoutBuilderItem {
  final ExerciseModel exercise;
  final ExerciseEntryResult entryData;
  final String _key;

  ExerciseItem({required this.exercise, required this.entryData})
      : _key = '${exercise.id}_${DateTime.now().microsecondsSinceEpoch}';

  @override
  String get uniqueKey => _key;

  /// Özet metni (ör: "12 × 30 kg")
  String get summary => entryData.summaryText;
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
  /// true ise düzenleme modunda açılır (buton metinleri değişir).
  final bool isEditMode;

  const CreateWorkoutScreen({super.key, this.isEditMode = false});

  @override
  State<CreateWorkoutScreen> createState() => _CreateWorkoutScreenState();
}

class _CreateWorkoutScreenState extends State<CreateWorkoutScreen> {
  final List<WorkoutBuilderItem> _items = [];

  /// Kullanıcı bir değişiklik yaptı mı?
  bool _isDirty = false;

  // ═══════════════════════════════════════════════════
  // DIRTY SETTER — Her mutasyonda çağrılır
  // ═══════════════════════════════════════════════════

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  // ═══════════════════════════════════════════════════
  // AKSİYONLAR
  // ═══════════════════════════════════════════════════

  Future<void> _addExercise() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => const ExerciseLibraryScreen(isSelectionMode: true),
      ),
    );

    if (result != null && mounted) {
      final exercise = result['exercise'] as ExerciseModel;
      final entry = result['entry'] as ExerciseEntryResult;
      setState(() {
        _items.add(ExerciseItem(exercise: exercise, entryData: entry));
      });
      _markDirty();
    }
  }

  Future<void> _addRest() async {
    final result = await showRestEntryDrawer(context);
    if (result != null && mounted) {
      setState(() {
        _items.add(RestItem(seconds: result.seconds));
      });
      _markDirty();
    }
  }

  void _duplicateItem(int index) {
    final item = _items[index];
    setState(() {
      if (item is ExerciseItem) {
        _items.insert(
          index + 1,
          ExerciseItem(exercise: item.exercise, entryData: item.entryData),
        );
      } else if (item is RestItem) {
        _items.insert(index + 1, RestItem(seconds: item.seconds));
      }
    });
    _markDirty();
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index));
    _markDirty();
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
    _markDirty();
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
    Navigator.of(context).pop(_items);
  }

  // ═══════════════════════════════════════════════════
  // GERİ TUŞU / ÇIKIŞ ONAYI
  // ═══════════════════════════════════════════════════

  Future<void> _handleBackPress() async {
    if (!_isDirty) {
      Navigator.of(context).pop();
      return;
    }
    await _showExitConfirmDialog();
  }

  Future<void> _showExitConfirmDialog() async {
    final saveLabel = widget.isEditMode ? 'GÜNCELLE' : 'KAYDET';
    final exitLabel =
        widget.isEditMode ? 'GÜNCELLEMEDEN ÇIK' : 'KAYDETMEDEN ÇIK';

    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Başlık
                Text(
                  'Emin misin?',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),

                // Açıklama
                Text(
                  'Çıkış yaparsan antrenman kaydedilmeyecektir.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),

                // 1) KAYDET / GÜNCELLE — siyah buton
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop(); // dialog kapat
                      _save(); // kaydet ve çık
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      saveLabel,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 2) KAYDETMEDEN ÇIK / GÜNCELLEMEDEN ÇIK — outline buton
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop(); // dialog kapat
                      Navigator.of(context).pop(); // sayfadan çık
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      side: BorderSide(
                        color: AppColors.primary.withOpacity(0.4),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      exitLabel,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // 3) Vazgeç — düz metin butonu
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Vazgeç',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey.shade500,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.grey.shade400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD — PopScope ile sarmalanmış
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _showExitConfirmDialog();
        }
      },
      child: Scaffold(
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
      ),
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
            onTap: _handleBackPress,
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
            widget.isEditMode ? 'Antrenmanı Düzenle' : 'Antrenman Oluştur',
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
  // ÜST AKSİYON BUTONLARI — Beyaz zemin, siyah yazı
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.fitness_center_rounded,
                      color: Colors.black,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Egzersiz Ekle',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.timer_rounded,
                      color: Colors.black,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Dinlenme Ekle',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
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
          Icon(
            Icons.drag_handle_rounded,
            color: Colors.grey.shade300,
            size: 22,
          ),
          const SizedBox(width: 10),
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
                  item.summary,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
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
          Icon(
            Icons.drag_handle_rounded,
            color: Colors.grey.shade300,
            size: 22,
          ),
          const SizedBox(width: 10),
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
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Text(
              widget.isEditMode ? 'GÜNCELLE' : 'KAYDET',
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
