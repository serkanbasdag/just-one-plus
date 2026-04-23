// ─────────────────────────────────────────────────────
// Just One+ — Mock Antrenman Verisi
// Dinamik model mimarisine dayalı sahte veri servisi.
// İleride Supabase RPC / REST ile değiştirilecek.
// ─────────────────────────────────────────────────────

import '../domain/models/equipment_model.dart';
import '../domain/models/exercise_model.dart';
import '../domain/models/exercise_history_model.dart';
import '../domain/models/workout_set_model.dart';
import '../domain/models/workout_session_model.dart';

/// Mock antrenman veri servisi.
///
/// UI katmanı bu sınıftan veri çeker.
/// Admin paneli veya Supabase entegrasyonunda bu sınıf
/// gerçek bir repository ile değiştirilecektir.
abstract final class MockWorkoutData {
  // ═══════════════════════════════════════════════════
  // KULLANICININ OLUŞTURDUGU ANTRENMANLAR (In-memory)
  // ═══════════════════════════════════════════════════

  static final List<Map<String, dynamic>> myWorkouts = [];

  // ═══════════════════════════════════════════════════
  // GLOBAL FAVORİ STATE (In-memory)
  // ═══════════════════════════════════════════════════

  /// Favorilenen antrenman isimleri (ileride ID bazlı olacak).
  static final Set<String> favoriteWorkoutNames = {};

  /// Favorilenen egzersiz ID'leri.
  static final Set<String> favoriteExerciseIds = {};

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KATALOĞU
  // ═══════════════════════════════════════════════════

  static const List<ExerciseModel> exercises = [
    ExerciseModel(
      id: 'ex-001', name: 'Bench Press', targetMuscle: 'Göğüs', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Sırt üstü bench\'e uzanın. Barı göğüs hizasında kavrayın. Barı kontrollü şekilde göğsünüze indirin, ardından yukarı itin. Dirseklerinizi 45 derece açıda tutun. Nefes kontrolünü sağlayın: indirirken nefes alın, iterken verin.',
      videoUrl: 'https://storage.example.com/videos/bench-press.mp4',
      imageUrl: 'https://picsum.photos/seed/bench/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/chest-anatomy/600/400',
      coverImageUrl: 'https://images.unsplash.com/photo-1534368959876-26bf04f2c947?w=400&h=500&fit=crop',
      primaryMuscles: ['chest'],
      secondaryMuscles: ['shoulders', 'triceps'],
      alternativeExerciseIds: ['ex-011', 'ex-021', 'ex-015', 'ex-031', 'ex-025'],
    ),
    ExerciseModel(
      id: 'ex-002', name: 'Squat', targetMuscle: 'Bacak', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Ayaklarınızı omuz genişliğinde açın. Barı trapezlerinize yerleştirin. Kalçanızı geriye iterek diz kırışımının altına inin. Sırtınızı düz tutun, dizleriniz ayak uçlarınızı geçmesin. Topuklarınıza basarak yukarı kalkın.',
      videoUrl: 'https://storage.example.com/videos/squat.mp4',
      imageUrl: 'https://picsum.photos/seed/squat/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/leg-anatomy/600/400',
      primaryMuscles: ['quadriceps', 'glutes'],
      secondaryMuscles: ['hamstrings', 'core'],
      alternativeExerciseIds: ['ex-012', 'ex-008', 'ex-035', 'ex-040'],
    ),
    ExerciseModel(
      id: 'ex-003', name: 'Deadlift', targetMuscle: 'Sırt', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Barın önünde ayaklarınız kalça genişliğinde durun. Eğilerek barı kavrayın. Sırtınızı düz tutarak kalçanızı iterek kalkın. Bar vücudunuza yakın hareket etmeli. Tam dik pozisyona geldiğinizde kalçanızı sıkın.',
      videoUrl: 'https://storage.example.com/videos/deadlift.mp4',
      imageUrl: 'https://picsum.photos/seed/deadlift/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy/600/400',
      primaryMuscles: ['back', 'hamstrings'],
      secondaryMuscles: ['glutes', 'forearms', 'traps'],
      alternativeExerciseIds: ['ex-027', 'ex-036', 'ex-013'],
    ),
    ExerciseModel(
      id: 'ex-004', name: 'Shoulder Press', targetMuscle: 'Omuz', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Dumbbell\'ları omuz hizasında tutun. Dirsekler 90 derece bükülü, avuç içleri öne bakacak. Ağırlıkları kontrollü şekilde yukarı itin ve kollarınızı tamamen uzatın. Yavaşça başlangıç pozisyonuna dönün.',
      imageUrl: 'https://picsum.photos/seed/shoulder/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/shoulder-anatomy/600/400',
      primaryMuscles: ['shoulders'],
      secondaryMuscles: ['triceps', 'traps'],
      alternativeExerciseIds: ['ex-023', 'ex-014', 'ex-024', 'ex-038'],
    ),
    ExerciseModel(
      id: 'ex-005', name: 'Lat Pulldown', targetMuscle: 'Sırt', equipment: 'Kablo',
      exerciseType: 'Kuvvet',
      instructions: 'Lat pulldown makinesine oturun, dizlerinizi pedlerin altına sabitleyin. Barı geniş tutuşla kavrayın. Göğsünüze doğru çekin, kürek kemiklerini sıkıştırın. Kontrollü şekilde yukarı bırakın.',
      imageUrl: 'https://picsum.photos/seed/latpull/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy2/600/400',
      primaryMuscles: ['lats'],
      secondaryMuscles: ['biceps', 'rear_delts'],
      alternativeExerciseIds: ['ex-010', 'ex-026', 'ex-032'],
    ),
    ExerciseModel(
      id: 'ex-006', name: 'Bicep Curl', targetMuscle: 'Kol', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Ayakta dik durun, her iki elde birer dumbbell tutun. Dirseklerinizi sabit tutarak ağırlıkları omuz hizasına kadar kaldırın. Bicepi sıkıştırın ve yavaşça indirin. Vücudunuzu sallamayın.',
      imageUrl: 'https://picsum.photos/seed/bicep/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/arm-anatomy/600/400',
      primaryMuscles: ['biceps'],
      secondaryMuscles: ['forearms', 'brachialis'],
      alternativeExerciseIds: ['ex-016', 'ex-033'],
    ),
    ExerciseModel(
      id: 'ex-007', name: 'Tricep Pushdown', targetMuscle: 'Kol', equipment: 'Kablo',
      exerciseType: 'Kuvvet',
      instructions: 'Kablo makinesinin önünde durun, barı veya ipi omuz genişliğinde kavrayın. Dirseklerinizi gövdenize yapıştırın. Barı aşağı doğru itin, kolları tam uzatın. Kontrollü şekilde geri bırakın.',
      imageUrl: 'https://picsum.photos/seed/tricep/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/arm-anatomy2/600/400',
      primaryMuscles: ['triceps'],
      secondaryMuscles: ['shoulders'],
    ),
    ExerciseModel(
      id: 'ex-008', name: 'Leg Press', targetMuscle: 'Bacak', equipment: 'Makine',
      exerciseType: 'Kuvvet',
      instructions: 'Makineye oturun, ayaklarınızı omuz genişliğinde platforma yerleştirin. Güvenlik kollarını bırakın. Dizlerinizi 90 dereceye kadar bükün, ardından topuklarınızla iterek başlangıç pozisyonuna dönün.',
      imageUrl: 'https://picsum.photos/seed/legpress/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/leg-anatomy2/600/400',
      primaryMuscles: ['quadriceps', 'glutes'],
      secondaryMuscles: ['hamstrings', 'calves'],
    ),
    ExerciseModel(
      id: 'ex-009', name: 'Plank', targetMuscle: 'Core', equipment: 'Bodyweight',
      exerciseType: 'İzometrik',
      instructions: 'Yüzüstü pozisyonda dirseklerinizi omuzlarınızın altına yerleştirin. Vücudunuzu düz bir çizgi halinde tutun. Karın kaslarınızı sıkın, kalçanız ne düşsün ne yükselsin. Pozisyonu koruyun.',
      imageUrl: 'https://picsum.photos/seed/plank/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/core-anatomy/600/400',
      primaryMuscles: ['core'],
      secondaryMuscles: ['shoulders', 'glutes'],
    ),
    ExerciseModel(
      id: 'ex-010', name: 'Pull Up', targetMuscle: 'Sırt', equipment: 'Bodyweight',
      exerciseType: 'Kuvvet',
      instructions: 'Barfikse geniş tutuşla asılın. Kürek kemiklerinizi birbirine yaklaştırarak çenenizi barın üstüne çekin. Kontrollü inin. Bacaklarınızı sallamayın, momentum kullanmayın.',
      imageUrl: 'https://picsum.photos/seed/pullup/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy3/600/400',
      primaryMuscles: ['lats', 'upper_back'],
      secondaryMuscles: ['biceps', 'core'],
    ),
    ExerciseModel(
      id: 'ex-011', name: 'Incline Bench Press', targetMuscle: 'Göğüs', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Bench\'i 30-45 derece eğime alın. Barı göğsünüzün üst kısmına indirin. Kontrollü şekilde yukarı itin. Üst göğüs kaslarına odaklanın.',
      imageUrl: 'https://picsum.photos/seed/incline/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/chest-anatomy2/600/400',
      primaryMuscles: ['upper_chest'],
      secondaryMuscles: ['shoulders', 'triceps'],
    ),
    ExerciseModel(
      id: 'ex-012', name: 'Front Squat', targetMuscle: 'Bacak', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Barı ön deltoidlerinize yerleştirin, dirseklerinizi yukarı kaldırın. Dik bir gövde ile çömelin. Dizleriniz ayak uçlarını takip etsin. Topuklardan iterek kalkın.',
      imageUrl: 'https://picsum.photos/seed/frontsquat/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/quad-anatomy/600/400',
      primaryMuscles: ['quadriceps'],
      secondaryMuscles: ['core', 'glutes'],
    ),
    ExerciseModel(
      id: 'ex-013', name: 'Bent Over Row', targetMuscle: 'Sırt', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Öne eğilin, sırtınız yere paralele yakın. Barı omuz genişliğinde kavrayın. Barı göbeğinize doğru çekin, kürek kemiklerini sıkıştırın. Kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/bentrow/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy4/600/400',
      primaryMuscles: ['back', 'lats'],
      secondaryMuscles: ['biceps', 'rear_delts'],
    ),
    ExerciseModel(
      id: 'ex-014', name: 'Lateral Raise', targetMuscle: 'Omuz', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Ayakta dik durun. Dumbbell\'ları yanlarda tutun. Kollarınızı hafif bükük tutarak omuz hizasına kadar yana kaldırın. Kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/lateral/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/shoulder-anatomy2/600/400',
      primaryMuscles: ['side_delts'],
      secondaryMuscles: ['traps'],
    ),
    ExerciseModel(
      id: 'ex-015', name: 'Cable Fly', targetMuscle: 'Göğüs', equipment: 'Kablo',
      exerciseType: 'Kuvvet',
      instructions: 'Kablo makinesinin ortasında durun. Kollarınızı yana açık pozisyonda başlayın. Göğsünüzün önünde birleştirin, göğüs kaslarını sıkıştırın. Yavaşça geri açın.',
      imageUrl: 'https://picsum.photos/seed/cablefly/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/chest-anatomy3/600/400',
      primaryMuscles: ['chest'],
      secondaryMuscles: ['front_delts'],
    ),
    ExerciseModel(
      id: 'ex-016', name: 'Hammer Curl', targetMuscle: 'Kol', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Dumbbell\'ları nötr tutuşla (avuç içleri birbirine bakacak) tutun. Dirseklerinizi sabit tutarak yukarı kaldırın. Brachialis ve ön kola odaklanın.',
      imageUrl: 'https://picsum.photos/seed/hammer/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/arm-anatomy3/600/400',
      primaryMuscles: ['biceps', 'brachialis'],
      secondaryMuscles: ['forearms'],
    ),
    ExerciseModel(
      id: 'ex-017', name: 'Skull Crusher', targetMuscle: 'Kol', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Sırt üstü bench\'e uzanın. EZ barı dar tutuşla kavrayın. Kollarınızı dik tutarak barı alnınıza doğru indirin. Tricepsleri sıkarak yukarı itin.',
      imageUrl: 'https://picsum.photos/seed/skull/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/tricep-anatomy/600/400',
      primaryMuscles: ['triceps'],
      secondaryMuscles: ['chest', 'shoulders'],
    ),
    ExerciseModel(
      id: 'ex-018', name: 'Leg Extension', targetMuscle: 'Bacak', equipment: 'Makine',
      exerciseType: 'Kuvvet',
      instructions: 'Makineye oturun, pedi ayak bileklerinizin üstüne ayarlayın. Bacaklarınızı tam uzatın ve quadricepsleri sıkın. Kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/legext/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/quad-anatomy2/600/400',
      primaryMuscles: ['quadriceps'],
      secondaryMuscles: [],
    ),
    ExerciseModel(
      id: 'ex-019', name: 'Leg Curl', targetMuscle: 'Bacak', equipment: 'Makine',
      exerciseType: 'Kuvvet',
      instructions: 'Yüzüstü leg curl makinesine uzanın. Pedi topuklarınızın üstüne ayarlayın. Topuklarınızı kalçanıza doğru çekin. Hamstringleri sıkıştırın ve yavaşça bırakın.',
      imageUrl: 'https://picsum.photos/seed/legcurl/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/hamstring-anatomy/600/400',
      primaryMuscles: ['hamstrings'],
      secondaryMuscles: ['calves'],
    ),
    ExerciseModel(
      id: 'ex-020', name: 'Calf Raise', targetMuscle: 'Bacak', equipment: 'Makine',
      exerciseType: 'Kuvvet',
      instructions: 'Ayak parmaklarınızın ön kısmıyla platforma basın. Topuklarınızı olabildiğince yukarı kaldırın. Üst noktada 1-2 saniye bekleyin ve kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/calf/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/calf-anatomy/600/400',
      primaryMuscles: ['calves'],
      secondaryMuscles: [],
    ),
    ExerciseModel(
      id: 'ex-021', name: 'Dumbbell Fly', targetMuscle: 'Göğüs', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Bench\'e sırt üstü uzanın. Dumbbell\'ları göğsünüzün üstünde tutun. Kollarınızı hafif bükük tutarak yana doğru açın. Göğüs kaslarını sıkarak kapatın.',
      imageUrl: 'https://picsum.photos/seed/dbfly/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/chest-anatomy4/600/400',
      primaryMuscles: ['chest'],
      secondaryMuscles: ['front_delts'],
    ),
    ExerciseModel(
      id: 'ex-022', name: 'T-Bar Row', targetMuscle: 'Sırt', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'T-bar row aparatına eğilin. V-tutamağı kavrayın. Ağırlığı göğsünüze doğru çekin. Kürek kemiklerini sıkıştırın, kontrollü bırakın.',
      imageUrl: 'https://picsum.photos/seed/tbar/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy5/600/400',
      primaryMuscles: ['back', 'lats'],
      secondaryMuscles: ['biceps', 'rear_delts'],
    ),
    ExerciseModel(
      id: 'ex-023', name: 'Arnold Press', targetMuscle: 'Omuz', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Dumbbell\'ları göğüs hizasında, avuç içleri size bakacak şekilde tutun. Yukarı iterken bileklerinizi döndürün. Tepe noktasında avuç içleri öne baksın.',
      imageUrl: 'https://picsum.photos/seed/arnold/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/shoulder-anatomy3/600/400',
      primaryMuscles: ['shoulders'],
      secondaryMuscles: ['triceps', 'traps'],
    ),
    ExerciseModel(
      id: 'ex-024', name: 'Face Pull', targetMuscle: 'Omuz', equipment: 'Kablo',
      exerciseType: 'Kuvvet',
      instructions: 'Kablo makinesini göz hizasına ayarlayın. İp tutamağı kavrayın. İpi yüzünüze doğru çekin, dirseklerinizi yukarı tutun. Arka deltoid ve rotator cuff kaslarına odaklanın.',
      imageUrl: 'https://picsum.photos/seed/facepull/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/reardelt-anatomy/600/400',
      primaryMuscles: ['rear_delts'],
      secondaryMuscles: ['traps', 'rotator_cuff'],
    ),
    ExerciseModel(
      id: 'ex-025', name: 'Dip', targetMuscle: 'Göğüs', equipment: 'Bodyweight',
      exerciseType: 'Kuvvet',
      instructions: 'Paralel barlara tutunun. Hafif öne eğilin. Dirseklerinizi 90 dereceye kadar bükün. Göğüs ve tricepsleri kullanarak yukarı itin.',
      imageUrl: 'https://picsum.photos/seed/dip/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/chest-anatomy5/600/400',
      primaryMuscles: ['chest', 'triceps'],
      secondaryMuscles: ['front_delts'],
    ),
    ExerciseModel(
      id: 'ex-026', name: 'Chin Up', targetMuscle: 'Sırt', equipment: 'Bodyweight',
      exerciseType: 'Kuvvet',
      instructions: 'Barfikse supine (avuç içleri size bakacak) tutuşla asılın. Çenenizi barın üstüne çekin. Bicep ve sırt kaslarını birlikte çalıştırın.',
      imageUrl: 'https://picsum.photos/seed/chinup/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy6/600/400',
      primaryMuscles: ['lats', 'biceps'],
      secondaryMuscles: ['rear_delts', 'core'],
    ),
    ExerciseModel(
      id: 'ex-027', name: 'Romanian Deadlift', targetMuscle: 'Bacak', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Barı kalça genişliğinde kavrayın. Dizlerinizi hafif bükük tutun. Kalçayı geriye iterek barı bacaklar boyunca indirin. Hamstringleri hissedince geri kalkın.',
      imageUrl: 'https://picsum.photos/seed/rdl/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/hamstring-anatomy2/600/400',
      primaryMuscles: ['hamstrings', 'glutes'],
      secondaryMuscles: ['lower_back'],
    ),
    ExerciseModel(
      id: 'ex-028', name: 'Hip Thrust', targetMuscle: 'Bacak', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Sırtınızı bench\'e dayayın. Barı kalça kıvrımınıza yerleştirin. Topuklarınızdan iterek kalçanızı yukarı kaldırın. Üst noktada glute\'ları sıkıştırın.',
      imageUrl: 'https://picsum.photos/seed/hipthrust/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/glute-anatomy/600/400',
      primaryMuscles: ['glutes'],
      secondaryMuscles: ['hamstrings', 'core'],
    ),
    ExerciseModel(
      id: 'ex-029', name: 'Russian Twist', targetMuscle: 'Core', equipment: 'Bodyweight',
      exerciseType: 'Kuvvet',
      instructions: 'Yere oturun, dizlerinizi bükün. Gövdenizi hafif geriye yatırın. Ellerinizi birleştirin ve gövdenizi sağa sola döndürün. Oblik kasları hedef alın.',
      imageUrl: 'https://picsum.photos/seed/russiantwist/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/core-anatomy2/600/400',
      primaryMuscles: ['obliques', 'core'],
      secondaryMuscles: ['hip_flexors'],
    ),
    ExerciseModel(
      id: 'ex-030', name: 'Mountain Climber', targetMuscle: 'Core', equipment: 'Bodyweight',
      exerciseType: 'Kardiyo',
      instructions: 'Plank pozisyonunda başlayın. Dizlerinizi sırayla göğsünüze doğru çekin. Hızlı ve ritmik hareket edin. Core\'unuzu sıkı tutun.',
      imageUrl: 'https://picsum.photos/seed/mountain/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/core-anatomy3/600/400',
      primaryMuscles: ['core'],
      secondaryMuscles: ['shoulders', 'quadriceps'],
    ),
    ExerciseModel(
      id: 'ex-031', name: 'Push Up', targetMuscle: 'Göğüs', equipment: 'Bodyweight',
      exerciseType: 'Kuvvet',
      instructions: 'Ellerinizi omuz genişliğinde yere koyun. Vücudunuzu düz tutun. Göğsünüz yere değecek şekilde inin. Kollarınızı iterek kalkın.',
      imageUrl: 'https://picsum.photos/seed/pushup/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/chest-anatomy6/600/400',
      primaryMuscles: ['chest'],
      secondaryMuscles: ['triceps', 'front_delts'],
    ),
    ExerciseModel(
      id: 'ex-032', name: 'Cable Row', targetMuscle: 'Sırt', equipment: 'Kablo',
      exerciseType: 'Kuvvet',
      instructions: 'Seated row makinesine oturun. V-tutamağı kavrayın. Göğsünüze doğru çekin, kürek kemiklerini sıkıştırın. Kontrollü bırakın.',
      imageUrl: 'https://picsum.photos/seed/cablerow/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy7/600/400',
      primaryMuscles: ['back', 'lats'],
      secondaryMuscles: ['biceps'],
    ),
    ExerciseModel(
      id: 'ex-033', name: 'Preacher Curl', targetMuscle: 'Kol', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Preacher bench\'e oturun, kollarınızı pede dayayın. EZ barı kavrayın. Barı yukarı kaldırın, bicepi sıkıştırın. Tam ROM ile indirin.',
      imageUrl: 'https://picsum.photos/seed/preacher/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/bicep-anatomy/600/400',
      primaryMuscles: ['biceps'],
      secondaryMuscles: ['forearms'],
    ),
    ExerciseModel(
      id: 'ex-034', name: 'Overhead Tricep Extension', targetMuscle: 'Kol', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Dumbbell\'ı iki elinizle başınızın arkasında tutun. Dirseklerinizi sabit tutarak ağırlığı yukarı itin. Tricepsleri sıkıştırın ve kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/overhead/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/tricep-anatomy2/600/400',
      primaryMuscles: ['triceps'],
      secondaryMuscles: ['shoulders'],
    ),
    ExerciseModel(
      id: 'ex-035', name: 'Bulgarian Split Squat', targetMuscle: 'Bacak', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Bir ayağınızı arkadaki bench\'e koyun. Ön bacakla derin bir lunge yapın. Ön diz 90 dereceye gelene kadar inin. Topuktan iterek kalkın.',
      imageUrl: 'https://picsum.photos/seed/bulgarian/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/quad-anatomy3/600/400',
      primaryMuscles: ['quadriceps', 'glutes'],
      secondaryMuscles: ['hamstrings', 'core'],
    ),
    ExerciseModel(
      id: 'ex-036', name: 'Sumo Deadlift', targetMuscle: 'Bacak', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Geniş bir duruş alın, ayak uçları dışa bakacak. Barı dar tutuşla kavrayın. Kalçanızı geriye iterek kalkın. İç bacak ve glute\'lara odaklanın.',
      imageUrl: 'https://picsum.photos/seed/sumo/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/adductor-anatomy/600/400',
      primaryMuscles: ['glutes', 'adductors'],
      secondaryMuscles: ['hamstrings', 'quadriceps'],
    ),
    ExerciseModel(
      id: 'ex-037', name: 'Pendlay Row', targetMuscle: 'Sırt', equipment: 'Barbell',
      exerciseType: 'Kuvvet',
      instructions: 'Sırtınız yere paralel olacak şekilde eğilin. Barı yerden patlayıcı şekilde göğsünüze çekin. Her tekrarda barı yere bırakın. Sıkı form koruyun.',
      imageUrl: 'https://picsum.photos/seed/pendlay/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/back-anatomy8/600/400',
      primaryMuscles: ['back', 'lats'],
      secondaryMuscles: ['biceps', 'rear_delts'],
    ),
    ExerciseModel(
      id: 'ex-038', name: 'Rear Delt Fly', targetMuscle: 'Omuz', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Öne eğilin veya incline bench\'e yüzüstü uzanın. Dumbbell\'ları yana doğru kaldırın. Arka deltoidleri sıkıştırın. Kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/reardelt/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/reardelt-anatomy2/600/400',
      primaryMuscles: ['rear_delts'],
      secondaryMuscles: ['traps', 'rhomboids'],
    ),
    ExerciseModel(
      id: 'ex-039', name: 'Hanging Leg Raise', targetMuscle: 'Core', equipment: 'Bodyweight',
      exerciseType: 'Kuvvet',
      instructions: 'Barfikse asılın. Bacaklarınızı düz tutarak yere paralel olana kadar kaldırın. Alt karın kaslarını sıkıştırın. Sallanmadan kontrollü indirin.',
      imageUrl: 'https://picsum.photos/seed/legraise/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/core-anatomy4/600/400',
      primaryMuscles: ['core', 'hip_flexors'],
      secondaryMuscles: ['obliques'],
    ),
    ExerciseModel(
      id: 'ex-040', name: 'Goblet Squat', targetMuscle: 'Bacak', equipment: 'Dumbbell',
      exerciseType: 'Kuvvet',
      instructions: 'Dumbbell\'ı göğsünüze yakın, dikey tutun. Omuz genişliğinde durun. Derin squat yapın, dirsekleriniz dizlerinizin iç kısmına değsin. Topuktan iterek kalkın.',
      imageUrl: 'https://picsum.photos/seed/goblet/400/300',
      anatomicalImageUrl: 'https://picsum.photos/seed/quad-anatomy4/600/400',
      primaryMuscles: ['quadriceps', 'glutes'],
      secondaryMuscles: ['core'],
    ),
  ];

  // ═══════════════════════════════════════════════════
  // TEÇHİZAT KATALOĞU (CMS-Ready)
  // ═══════════════════════════════════════════════════

  static const List<EquipmentModel> equipments = [
    EquipmentModel(id: 'eq-01', name: 'Barbell', filterKey: 'Barbell'),
    EquipmentModel(id: 'eq-02', name: 'Dambıl', filterKey: 'Dumbbell'),
    EquipmentModel(id: 'eq-03', name: 'Kablo Makinesi', filterKey: 'Kablo'),
    EquipmentModel(id: 'eq-04', name: 'Vücut Ağırlığı', filterKey: 'Bodyweight'),
    EquipmentModel(id: 'eq-05', name: 'Kaldıraç Makinesi', filterKey: 'Makine'),
    EquipmentModel(id: 'eq-06', name: 'EZ Bar', filterKey: 'EZ Bar'),
    EquipmentModel(id: 'eq-07', name: 'Kettlebell', filterKey: 'Kettlebell'),
    EquipmentModel(id: 'eq-08', name: 'Sağlık Topu', filterKey: 'Sağlık Topu'),
    EquipmentModel(id: 'eq-09', name: 'Güç Kızağı', filterKey: 'Güç Kızağı'),
    EquipmentModel(id: 'eq-10', name: 'Direnç Bandı', filterKey: 'Direnç Bandı'),
    EquipmentModel(id: 'eq-11', name: 'Köpük Rulo', filterKey: 'Köpük Rulo'),
    EquipmentModel(id: 'eq-12', name: 'Masaj Topu', filterKey: 'Masaj Topu'),
    EquipmentModel(id: 'eq-13', name: 'Atlama İpi', filterKey: 'Atlama İpi'),
    EquipmentModel(id: 'eq-14', name: 'Stabilite Topu', filterKey: 'Stabilite Topu'),
    EquipmentModel(id: 'eq-15', name: 'Power Sling', filterKey: 'Power Sling'),
    EquipmentModel(id: 'eq-16', name: 'Trap Bar', filterKey: 'Trap Bar'),
    EquipmentModel(id: 'eq-17', name: 'Karın Tekerleği', filterKey: 'Karın Tekerleği'),
    EquipmentModel(id: 'eq-18', name: 'Kızak Makinesi', filterKey: 'Makine'),
    EquipmentModel(id: 'eq-19', name: 'Smith Makinesi', filterKey: 'Smith Makinesi'),
    EquipmentModel(id: 'eq-20', name: 'Ek Ağırlık', filterKey: 'Ek Ağırlık'),
    EquipmentModel(id: 'eq-21', name: 'Bant', filterKey: 'Bant'),
    EquipmentModel(id: 'eq-22', name: 'Antrenman Halatı', filterKey: 'Antrenman Halatı'),
    EquipmentModel(id: 'eq-23', name: 'Bosu Topu', filterKey: 'Bosu Topu'),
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
      assignerName: 'Serkan Başdağ',
      assignerRole: 'Eğitmen',
      assignedDate: DateTime(2026, 4, 18),
      isRead: false,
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
      assignerName: 'Serkan Başdağ',
      assignerRole: 'Eğitmen',
      assignedDate: DateTime(2026, 4, 15),
      isRead: true,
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
    WorkoutSessionModel(
      id: 'tw-003',
      title: 'Kişisel Program C',
      subtitle: '40 dk • Orta Seviye',
      imageAsset: 'assets/images/bg1.jpg',
      estimatedMinutes: 40,
      difficulty: 'Orta Seviye',
      isFromTrainer: true,
      assignerName: 'Ayşe Yılmaz',
      assignerRole: 'Eğitmen',
      assignedDate: DateTime(2026, 4, 20),
      isRead: false,
    ),
    WorkoutSessionModel(
      id: 'tw-004',
      title: 'Sistem Önerisi: HIIT',
      subtitle: '25 dk • Yüksek Yoğunluk',
      imageAsset: 'assets/images/bg3.jpg',
      estimatedMinutes: 25,
      difficulty: 'Yüksek Yoğunluk',
      isFromTrainer: true,
      assignerName: 'Just One+',
      assignerRole: 'Sistem',
      assignedDate: DateTime(2026, 4, 19),
      isRead: false,
    ),
  ];

  // ═══════════════════════════════════════════════════
  // ATANMIŞ ANTRENMAN SERVİSİ (DB-Ready Async API)
  // ═══════════════════════════════════════════════════

  /// Kullanıcıya atanmış tüm antrenmanları döndürür.
  /// İleride Supabase RPC çağrısıyla değiştirilecek.
  static Future<List<WorkoutSessionModel>> getAssignedWorkouts() async {
    // Network gecikmesi simülasyonu
    await Future.delayed(const Duration(milliseconds: 400));
    return List<WorkoutSessionModel>.from(trainerWorkouts);
  }

  /// Belirli bir atanmış antrenmanı okundu olarak işaretler.
  /// İleride Supabase UPDATE çağrısıyla değiştirilecek.
  static Future<void> markWorkoutAsRead(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final index = trainerWorkouts.indexWhere((w) => w.id == id);
    if (index != -1) {
      trainerWorkouts[index] = trainerWorkouts[index].copyWith(isRead: true);
    }
  }

  // ═══════════════════════════════════════════════════
  // ÖRNEK SET VERİSİ (Ghost Data demo)
  // ═══════════════════════════════════════════════════

  // ═══════════════════════════════════════════════════
  // EGZERSİZ GEÇMİŞ VERİSİ (Grafik & 1RM Analizi)
  // ═══════════════════════════════════════════════════

  /// Egzersiz ID → Geçmiş performans listesi.
  /// Sadece geçmiş verisi olan hareketler için veri bulunur.
  static final Map<String, List<ExerciseHistory>> exerciseHistoryMap = {
    // ── Bench Press (ex-001) — 5 veri noktası ──
    'ex-001': [
      ExerciseHistory(
        date: DateTime(2026, 1, 10),
        maxWeight: 60,
        maxVolume: 600, // 60kg × 10 tekrar
        calculated1RM: 80.0, // Epley: 60 × (1 + 10/30)
      ),
      ExerciseHistory(
        date: DateTime(2026, 1, 28),
        maxWeight: 65,
        maxVolume: 650,
        calculated1RM: 84.5,
      ),
      ExerciseHistory(
        date: DateTime(2026, 2, 14),
        maxWeight: 70,
        maxVolume: 700,
        calculated1RM: 89.8,
      ),
      ExerciseHistory(
        date: DateTime(2026, 3, 5),
        maxWeight: 72.5,
        maxVolume: 725,
        calculated1RM: 93.4,
      ),
      ExerciseHistory(
        date: DateTime(2026, 4, 1),
        maxWeight: 77.5,
        maxVolume: 775,
        calculated1RM: 98.2,
      ),
    ],

    // ── Plank (ex-009) — 4 veri noktası (İzometrik) ──
    'ex-009': [
      ExerciseHistory(
        date: DateTime(2026, 1, 12),
        maxWeight: 0,
        maxVolume: 60, // 60 saniye
        calculated1RM: 0,
      ),
      ExerciseHistory(
        date: DateTime(2026, 2, 8),
        maxWeight: 0,
        maxVolume: 75,
        calculated1RM: 0,
      ),
      ExerciseHistory(
        date: DateTime(2026, 3, 3),
        maxWeight: 0,
        maxVolume: 90,
        calculated1RM: 0,
      ),
      ExerciseHistory(
        date: DateTime(2026, 4, 2),
        maxWeight: 0,
        maxVolume: 120,
        calculated1RM: 0,
      ),
    ],
  };

  /// Belirli bir egzersiz ID'si için geçmiş verisini döndürür.
  /// Veri yoksa boş liste döner.
  static List<ExerciseHistory> getHistoryForExercise(String exerciseId) {
    return exerciseHistoryMap[exerciseId] ?? [];
  }

  /// Bench Press için ghost data'lı set örneği.

  // ═══════════════════════════════════════════════════
  // AKTİVİTE GÜNLÜĞü — Geçmiş Antrenman Kayıtları
  // ═══════════════════════════════════════════════════

  /// Mock geçmiş antrenman verileri.
  /// Her kayıt bir WorkoutSessionModel ve meta bilgi içerir.
  static final List<Map<String, dynamic>> activityHistory = [
    {
      'workout': WorkoutSessionModel(
        id: 'hist-001',
        title: 'Full Body Burner',
        subtitle: '45 dk • Yüksek Yoğunluk',
        imageAsset: 'assets/images/bg1.jpg',
        estimatedMinutes: 45,
        difficulty: 'Yüksek Yoğunluk',
        exercises: [
          ExerciseWithSets(exercise: exercises[0], sets: const []), // Bench Press
          ExerciseWithSets(exercise: exercises[1], sets: const []), // Squat
          ExerciseWithSets(exercise: exercises[2], sets: const []), // Deadlift
          ExerciseWithSets(exercise: exercises[8], sets: const []), // Plank
        ],
      ),
      'date': DateTime(2026, 4, 15, 9, 30),
      'elapsed': const Duration(minutes: 42, seconds: 15),
      'source': 'Kendi Rutinim',
    },
    {
      'workout': WorkoutSessionModel(
        id: 'hist-002',
        title: 'Üst Vücut Gücü',
        subtitle: '35 dk • Orta Seviye',
        imageAsset: 'assets/images/bg2.jpg',
        estimatedMinutes: 35,
        difficulty: 'Orta Seviye',
        exercises: [
          ExerciseWithSets(exercise: exercises[0], sets: const []), // Bench Press
          ExerciseWithSets(exercise: exercises[3], sets: const []), // Shoulder Press
          ExerciseWithSets(exercise: exercises[5], sets: const []), // Bicep Curl
        ],
      ),
      'date': DateTime(2026, 4, 13, 18, 0),
      'elapsed': const Duration(minutes: 35, seconds: 50),
      'source': 'Kendi Rutinim',
    },
    {
      'workout': const WorkoutSessionModel(
        id: 'hist-003',
        title: 'Serbest Antrenman',
        subtitle: '28 dk • Serbest',
        imageAsset: 'assets/images/bg3.jpg',
        estimatedMinutes: 28,
        difficulty: 'Serbest',
      ),
      'date': DateTime(2026, 4, 11, 7, 45),
      'elapsed': const Duration(minutes: 28, seconds: 30),
      'source': 'Serbest Antrenman',
    },
    {
      'workout': WorkoutSessionModel(
        id: 'hist-004',
        title: 'Alt Vücut Fokus',
        subtitle: '40 dk • Orta Seviye',
        imageAsset: 'assets/images/bg1.jpg',
        estimatedMinutes: 40,
        difficulty: 'Orta Seviye',
        exercises: [
          ExerciseWithSets(exercise: exercises[1], sets: const []), // Squat
          ExerciseWithSets(exercise: exercises[7], sets: const []), // Leg Press
          ExerciseWithSets(exercise: exercises[19], sets: const []), // Calf Raise
        ],
      ),
      'date': DateTime(2026, 4, 9, 16, 30),
      'elapsed': const Duration(minutes: 38, seconds: 20),
      'source': 'Eğitmen Programı',
    },
    {
      'workout': WorkoutSessionModel(
        id: 'hist-005',
        title: 'Push-Pull Split',
        subtitle: '45 dk • Orta Seviye',
        imageAsset: 'assets/images/bg2.jpg',
        estimatedMinutes: 45,
        difficulty: 'Orta Seviye',
        exercises: [
          ExerciseWithSets(exercise: exercises[0], sets: const []), // Bench Press
          ExerciseWithSets(exercise: exercises[4], sets: const []), // Lat Pulldown
          ExerciseWithSets(exercise: exercises[3], sets: const []), // Shoulder Press
          ExerciseWithSets(exercise: exercises[12], sets: const []), // Bent Over Row
        ],
      ),
      'date': DateTime(2026, 4, 7, 10, 0),
      'elapsed': const Duration(minutes: 44, seconds: 10),
      'source': 'Kendi Rutinim',
    },
  ];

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
