// ─────────────────────────────────────────────────────
// Just One+ — Mock Antrenman Verisi
// Dinamik model mimarisine dayalı sahte veri servisi.
// İleride Supabase RPC / REST ile değiştirilecek.
// ─────────────────────────────────────────────────────

import '../domain/models/exercise_model.dart';
import '../domain/models/workout_set_model.dart';
import '../domain/models/workout_session_model.dart';

/// Mock antrenman veri servisi.
///
/// UI katmanı bu sınıftan veri çeker.
/// Admin paneli veya Supabase entegrasyonunda bu sınıf
/// gerçek bir repository ile değiştirilecektir.
abstract final class MockWorkoutData {
  // ═══════════════════════════════════════════════════
  // EGZERSİZ KATALOĞU
  // ═══════════════════════════════════════════════════

  static const List<ExerciseModel> exercises = [
    ExerciseModel(id: 'ex-001', name: 'Bench Press', targetMuscle: 'Göğüs', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-002', name: 'Squat', targetMuscle: 'Bacak', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-003', name: 'Deadlift', targetMuscle: 'Sırt', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-004', name: 'Shoulder Press', targetMuscle: 'Omuz', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-005', name: 'Lat Pulldown', targetMuscle: 'Sırt', equipment: 'Kablo'),
    ExerciseModel(id: 'ex-006', name: 'Bicep Curl', targetMuscle: 'Kol', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-007', name: 'Tricep Pushdown', targetMuscle: 'Kol', equipment: 'Kablo'),
    ExerciseModel(id: 'ex-008', name: 'Leg Press', targetMuscle: 'Bacak', equipment: 'Makine'),
    ExerciseModel(id: 'ex-009', name: 'Plank', targetMuscle: 'Core', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-010', name: 'Pull Up', targetMuscle: 'Sırt', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-011', name: 'Incline Bench Press', targetMuscle: 'Göğüs', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-012', name: 'Front Squat', targetMuscle: 'Bacak', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-013', name: 'Bent Over Row', targetMuscle: 'Sırt', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-014', name: 'Lateral Raise', targetMuscle: 'Omuz', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-015', name: 'Cable Fly', targetMuscle: 'Göğüs', equipment: 'Kablo'),
    ExerciseModel(id: 'ex-016', name: 'Hammer Curl', targetMuscle: 'Kol', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-017', name: 'Skull Crusher', targetMuscle: 'Kol', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-018', name: 'Leg Extension', targetMuscle: 'Bacak', equipment: 'Makine'),
    ExerciseModel(id: 'ex-019', name: 'Leg Curl', targetMuscle: 'Bacak', equipment: 'Makine'),
    ExerciseModel(id: 'ex-020', name: 'Calf Raise', targetMuscle: 'Bacak', equipment: 'Makine'),
    ExerciseModel(id: 'ex-021', name: 'Dumbbell Fly', targetMuscle: 'Göğüs', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-022', name: 'T-Bar Row', targetMuscle: 'Sırt', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-023', name: 'Arnold Press', targetMuscle: 'Omuz', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-024', name: 'Face Pull', targetMuscle: 'Omuz', equipment: 'Kablo'),
    ExerciseModel(id: 'ex-025', name: 'Dip', targetMuscle: 'Göğüs', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-026', name: 'Chin Up', targetMuscle: 'Sırt', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-027', name: 'Romanian Deadlift', targetMuscle: 'Bacak', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-028', name: 'Hip Thrust', targetMuscle: 'Bacak', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-029', name: 'Russian Twist', targetMuscle: 'Core', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-030', name: 'Mountain Climber', targetMuscle: 'Core', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-031', name: 'Push Up', targetMuscle: 'Göğüs', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-032', name: 'Cable Row', targetMuscle: 'Sırt', equipment: 'Kablo'),
    ExerciseModel(id: 'ex-033', name: 'Preacher Curl', targetMuscle: 'Kol', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-034', name: 'Overhead Tricep Extension', targetMuscle: 'Kol', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-035', name: 'Bulgarian Split Squat', targetMuscle: 'Bacak', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-036', name: 'Sumo Deadlift', targetMuscle: 'Bacak', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-037', name: 'Pendlay Row', targetMuscle: 'Sırt', equipment: 'Barbell'),
    ExerciseModel(id: 'ex-038', name: 'Rear Delt Fly', targetMuscle: 'Omuz', equipment: 'Dumbbell'),
    ExerciseModel(id: 'ex-039', name: 'Hanging Leg Raise', targetMuscle: 'Core', equipment: 'Bodyweight'),
    ExerciseModel(id: 'ex-040', name: 'Goblet Squat', targetMuscle: 'Bacak', equipment: 'Dumbbell'),
  ];

  // ═══════════════════════════════════════════════════
  // TOP 10 ANTRENMAN LİSTESİ
  // ═══════════════════════════════════════════════════

  static const List<WorkoutSessionModel> top10Workouts = [
    WorkoutSessionModel(
      id: 'ws-001',
      title: 'Full Body Burner',
      subtitle: '45 dk • Yüksek Yoğunluk',
      imageAsset: 'assets/images/bg1.jpg',
      estimatedMinutes: 45,
      difficulty: 'Yüksek Yoğunluk',
    ),
    WorkoutSessionModel(
      id: 'ws-002',
      title: 'Üst Vücut Gücü',
      subtitle: '35 dk • Orta Seviye',
      imageAsset: 'assets/images/bg2.jpg',
      estimatedMinutes: 35,
      difficulty: 'Orta Seviye',
    ),
    WorkoutSessionModel(
      id: 'ws-003',
      title: 'HIIT Kardiyo',
      subtitle: '25 dk • İleri Seviye',
      imageAsset: 'assets/images/bg3.jpg',
      estimatedMinutes: 25,
      difficulty: 'İleri Seviye',
    ),
    WorkoutSessionModel(
      id: 'ws-004',
      title: 'Core & Stability',
      subtitle: '30 dk • Başlangıç',
      imageAsset: 'assets/images/bg1.jpg',
      estimatedMinutes: 30,
      difficulty: 'Başlangıç',
    ),
    WorkoutSessionModel(
      id: 'ws-005',
      title: 'Alt Vücut Fokus',
      subtitle: '40 dk • Orta Seviye',
      imageAsset: 'assets/images/bg2.jpg',
      estimatedMinutes: 40,
      difficulty: 'Orta Seviye',
    ),
    WorkoutSessionModel(
      id: 'ws-006',
      title: 'Tabata Inferno',
      subtitle: '20 dk • Yüksek Yoğunluk',
      imageAsset: 'assets/images/bg3.jpg',
      estimatedMinutes: 20,
      difficulty: 'Yüksek Yoğunluk',
    ),
    WorkoutSessionModel(
      id: 'ws-007',
      title: 'Fonksiyonel Güç',
      subtitle: '50 dk • İleri Seviye',
      imageAsset: 'assets/images/bg1.jpg',
      estimatedMinutes: 50,
      difficulty: 'İleri Seviye',
    ),
    WorkoutSessionModel(
      id: 'ws-008',
      title: 'Esneklik & Mobilite',
      subtitle: '30 dk • Her Seviye',
      imageAsset: 'assets/images/bg2.jpg',
      estimatedMinutes: 30,
      difficulty: 'Her Seviye',
    ),
    WorkoutSessionModel(
      id: 'ws-009',
      title: 'Push-Pull Split',
      subtitle: '45 dk • Orta Seviye',
      imageAsset: 'assets/images/bg3.jpg',
      estimatedMinutes: 45,
      difficulty: 'Orta Seviye',
    ),
    WorkoutSessionModel(
      id: 'ws-010',
      title: 'Sabah Enerjisi',
      subtitle: '20 dk • Başlangıç',
      imageAsset: 'assets/images/bg1.jpg',
      estimatedMinutes: 20,
      difficulty: 'Başlangıç',
    ),
  ];

  // ═══════════════════════════════════════════════════
  // EĞİTMENDEN GELENLER
  // ═══════════════════════════════════════════════════

  static final List<WorkoutSessionModel> trainerWorkouts = [
    WorkoutSessionModel(
      id: 'tw-001',
      title: 'Kişisel Program A',
      subtitle: '50 dk • Orta Seviye',
      imageAsset: 'assets/images/bg2.jpg',
      estimatedMinutes: 50,
      difficulty: 'Orta Seviye',
      isFromTrainer: true,
      exercises: [
        ExerciseWithSets(
          exercise: exercises[0], // Bench Press
          sets: [
            const WorkoutSetModel(
              id: 'set-001',
              setNumber: 1,
              previousWeight: 60,
              previousReps: 10,
              weight: 65,
              reps: 10,
              rpe: 7,
              isCompleted: true,
            ),
            const WorkoutSetModel(
              id: 'set-002',
              setNumber: 2,
              previousWeight: 60,
              previousReps: 10,
              weight: 65,
              reps: 8,
              rpe: 8,
              isCompleted: true,
            ),
            const WorkoutSetModel(
              id: 'set-003',
              setNumber: 3,
              previousWeight: 60,
              previousReps: 8,
            ),
          ],
          restSeconds: 120,
          trainerNote: 'Kontrollü negatif faz, 3 saniye indir.',
        ),
        ExerciseWithSets(
          exercise: exercises[4], // Lat Pulldown
          sets: const [
            WorkoutSetModel(
              id: 'set-004',
              setNumber: 1,
              previousWeight: 45,
              previousReps: 12,
            ),
            WorkoutSetModel(
              id: 'set-005',
              setNumber: 2,
              previousWeight: 45,
              previousReps: 12,
            ),
            WorkoutSetModel(
              id: 'set-006',
              setNumber: 3,
              previousWeight: 45,
              previousReps: 10,
              isDropSet: true,
            ),
          ],
          restSeconds: 90,
        ),
      ],
    ),
    WorkoutSessionModel(
      id: 'tw-002',
      title: 'Kişisel Program B',
      subtitle: '45 dk • İleri Seviye',
      imageAsset: 'assets/images/bg3.jpg',
      estimatedMinutes: 45,
      difficulty: 'İleri Seviye',
      isFromTrainer: true,
      exercises: [
        ExerciseWithSets(
          exercise: exercises[1], // Squat
          sets: const [
            WorkoutSetModel(
              id: 'set-007',
              setNumber: 1,
              previousWeight: 80,
              previousReps: 8,
            ),
            WorkoutSetModel(
              id: 'set-008',
              setNumber: 2,
              previousWeight: 80,
              previousReps: 8,
            ),
            WorkoutSetModel(
              id: 'set-009',
              setNumber: 3,
              previousWeight: 80,
              previousReps: 6,
            ),
          ],
          restSeconds: 150,
          trainerNote: 'Derin squat, kalça kırışımının altına in.',
        ),
        ExerciseWithSets(
          exercise: exercises[7], // Leg Press
          sets: const [
            WorkoutSetModel(
              id: 'set-010',
              setNumber: 1,
              previousWeight: 120,
              previousReps: 12,
            ),
            WorkoutSetModel(
              id: 'set-011',
              setNumber: 2,
              previousWeight: 120,
              previousReps: 12,
            ),
          ],
          restSeconds: 90,
        ),
      ],
    ),
    const WorkoutSessionModel(
      id: 'tw-003',
      title: 'Kişisel Program C',
      subtitle: '40 dk • Orta Seviye',
      imageAsset: 'assets/images/bg1.jpg',
      estimatedMinutes: 40,
      difficulty: 'Orta Seviye',
      isFromTrainer: true,
    ),
  ];

  // ═══════════════════════════════════════════════════
  // ÖRNEK SET VERİSİ (Ghost Data demo)
  // ═══════════════════════════════════════════════════

  /// Bench Press için ghost data'lı set örneği.
  static const List<WorkoutSetModel> sampleBenchPressSets = [
    WorkoutSetModel(
      id: 'demo-set-1',
      setNumber: 1,
      previousWeight: 60,
      previousReps: 10,
      weight: 65,
      reps: 10,
      rpe: 7,
      isCompleted: true,
    ),
    WorkoutSetModel(
      id: 'demo-set-2',
      setNumber: 2,
      previousWeight: 60,
      previousReps: 10,
      weight: 65,
      reps: 8,
      rpe: 8,
      isCompleted: true,
    ),
    WorkoutSetModel(
      id: 'demo-set-3',
      setNumber: 3,
      previousWeight: 60,
      previousReps: 8,
      // ── Henüz yapılmadı — ghost data gösterilecek ──
    ),
  ];
}
