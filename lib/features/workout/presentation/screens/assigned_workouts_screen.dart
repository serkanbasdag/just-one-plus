// ─────────────────────────────────────────────────────
// Just One+ — Bana Özel Atananlar Ekranı
// Eğitmen veya sistem tarafından atanmış antrenmanlar.
// WorkoutRoutineCard reuse — DRY prensibi.
// Mark-as-read: Kart tıklanınca "YENİ" badge'i söner.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/mock_workout_data.dart';
import '../../domain/models/workout_session_model.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../screens/workout_detail_screen.dart';

/// Kullanıcıya atanmış antrenmanları listeleyen ekran.
///
/// Mock veriler `MockWorkoutData.getAssignedWorkouts()` ile çekilir.
/// İleride Supabase entegrasyonunda sadece servis katmanı değişir.
class AssignedWorkoutsScreen extends StatefulWidget {
  const AssignedWorkoutsScreen({super.key});

  @override
  State<AssignedWorkoutsScreen> createState() => _AssignedWorkoutsScreenState();
}

class _AssignedWorkoutsScreenState extends State<AssignedWorkoutsScreen> {
  late Future<List<WorkoutSessionModel>> _assignedFuture;

  @override
  void initState() {
    super.initState();
    _assignedFuture = MockWorkoutData.getAssignedWorkouts();
  }

  /// Veriyi yeniden yükler (geri dönüşte badge güncellemesi için).
  void _refreshData() {
    setState(() {
      _assignedFuture = MockWorkoutData.getAssignedWorkouts();
    });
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
            const SizedBox(height: 8),
            Expanded(child: _buildBody()),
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
            'Bana Özel Atananlar',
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

  /// Liste gövdesi — FutureBuilder ile async veri.
  Widget _buildBody() {
    return FutureBuilder<List<WorkoutSessionModel>>(
      future: _assignedFuture,
      builder: (context, snapshot) {
        // ── Yükleniyor ──
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF00E5FF),
              strokeWidth: 2,
            ),
          );
        }

        // ── Hata ──
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Bir hata oluştu',
              style: GoogleFonts.inter(color: Colors.white54, fontSize: 14),
            ),
          );
        }

        final workouts = snapshot.data ?? [];

        // ── Boş durum ──
        if (workouts.isEmpty) {
          return _buildEmptyState();
        }

        // ── Liste ──
        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          itemCount: workouts.length,
          itemBuilder: (context, index) {
            final workout = workouts[index];
            return WorkoutRoutineCard(
              title: workout.title,
              backgroundImage: workout.imageAsset ?? 'assets/images/bg1.jpg',
              durationMinutes: workout.estimatedMinutes,
              difficulty: workout.difficulty,
              exerciseCount: workout.exercises.isNotEmpty
                  ? workout.exercises.length
                  : null,
              typeLabel: 'EĞİTMEN',
              typeIcon: Icons.school_rounded,
              isFavorited: workout.isFavorite,
              showFavoriteButton: false,
              isNew: !workout.isRead,
              assignerInfo: workout.assignerName != null
                  ? '${workout.assignerRole ?? "Eğitmen"} ${workout.assignerName}'
                  : null,
              onTap: () => _onWorkoutTap(workout),
            );
          },
        );
      },
    );
  }

  /// Kart tıklama — Mark as Read + Detay sayfasına git.
  Future<void> _onWorkoutTap(WorkoutSessionModel workout) async {
    // Okunmamışsa → okundu olarak işaretle
    if (!workout.isRead) {
      await MockWorkoutData.markWorkoutAsRead(workout.id);
    }

    if (!mounted) return;

    // Detay sayfasına Map<String, dynamic> olarak yönlendir
    // (mevcut WorkoutDetailScreen Map bekliyor)
    final workoutMap = <String, dynamic>{
      'name': workout.title,
      'sure': workout.estimatedMinutes,
      'seviye': workout.difficulty,
      'hedef': 'Genel Fitness',
      'kategori': 'Eğitmen Programı',
      'coverImage': workout.imageAsset ?? 'assets/images/bg1.jpg',
      'assignerName': workout.assignerName,
      'assignerRole': workout.assignerRole,
      'exercises': workout.exercises.map((ews) => {
        'type': 'exercise',
        'exerciseId': ews.exercise.id,
        'name': ews.exercise.name,
        'targetMuscle': ews.exercise.targetMuscle,
        'equipment': ews.exercise.equipment,
        'setCount': ews.sets.length,
      }).toList(),
    };

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkoutDetailScreen(workout: workoutMap),
      ),
    );

    // Geri dönüşte listeyi yenile (badge güncellemesi)
    if (mounted) _refreshData();
  }

  /// Boş durum ekranı.
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined,
              color: Colors.white.withOpacity(0.15), size: 72),
          const SizedBox(height: 16),
          Text(
            'Henüz atanmış antrenman yok',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Eğitmeniniz size antrenman atadığında\nburada görünecek.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white30,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
