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
    // ── GÖĞÜS (pectorals) ──
    ExerciseModel(
      id: 'ex-001', name: 'Bench Press', target: 'pectorals', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Sırt üstü bench\'e uzanın.', 'Barı göğüs hizasında kavrayın.', 'Barı kontrollü şekilde göğsünüze indirin, ardından yukarı itin.', 'Dirseklerinizi 45 derece açıda tutun.'], 'en': ['Lie flat on a bench.', 'Grip the bar at chest level.', 'Lower the bar to your chest in a controlled manner, then press up.', 'Keep your elbows at a 45-degree angle.']},
      thumbnailUrl: 'https://images.unsplash.com/photo-1534368959876-26bf04f2c947?w=400&h=500&fit=crop',
      synergists: ['delts', 'triceps'],
      alternativeExerciseIds: ['ex-011', 'ex-021', 'ex-015', 'ex-031', 'ex-025'],
    ),
    ExerciseModel(
      id: 'ex-002', name: 'Squat', target: 'glutes', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Ayaklarınızı omuz genişliğinde açın.', 'Barı trapezlerinize yerleştirin.', 'Kalçanızı geriye iterek diz kırışımının altına inin.', 'Topuklarınıza basarak yukarı kalkın.'], 'en': ['Stand with feet shoulder-width apart.', 'Place the bar on your traps.', 'Push your hips back and squat below parallel.', 'Drive through your heels to stand.']},
      synergists: ['quadriceps', 'hamstrings', 'core'],
      alternativeExerciseIds: ['ex-012', 'ex-008', 'ex-035', 'ex-040'],
    ),
    ExerciseModel(
      id: 'ex-003', name: 'Deadlift', target: 'lats', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Barın önünde kalça genişliğinde durun.', 'Eğilerek barı kavrayın.', 'Sırtınızı düz tutarak kalçanızı iterek kalkın.', 'Tam dik pozisyonda kalçanızı sıkın.'], 'en': ['Stand hip-width in front of the bar.', 'Hinge and grip the bar.', 'Keep your back flat and drive your hips to stand.', 'Squeeze glutes at the top.']},
      synergists: ['glutes', 'hamstrings', 'forearms', 'traps'],
      alternativeExerciseIds: ['ex-027', 'ex-036', 'ex-013'],
    ),
    ExerciseModel(
      id: 'ex-004', name: 'Shoulder Press', target: 'delts', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Dumbbell\'ları omuz hizasında tutun.', 'Ağırlıkları kontrollü şekilde yukarı itin.', 'Kollarınızı tamamen uzatın.', 'Yavaşça başlangıç pozisyonuna dönün.'], 'en': ['Hold dumbbells at shoulder height.', 'Press the weights overhead.', 'Fully extend your arms.', 'Lower slowly to start position.']},
      synergists: ['triceps', 'traps'],
      alternativeExerciseIds: ['ex-023', 'ex-014', 'ex-024', 'ex-038'],
    ),
    ExerciseModel(
      id: 'ex-005', name: 'Lat Pulldown', target: 'lats', equipment: 'cable',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Lat pulldown makinesine oturun.', 'Barı geniş tutuşla kavrayın.', 'Göğsünüze doğru çekin, kürek kemiklerini sıkıştırın.', 'Kontrollü şekilde yukarı bırakın.'], 'en': ['Sit at the lat pulldown machine.', 'Grip the bar wide.', 'Pull to your chest, squeezing shoulder blades.', 'Release slowly.']},
      synergists: ['biceps', 'rear_delts'],
      alternativeExerciseIds: ['ex-010', 'ex-026', 'ex-032'],
    ),
    ExerciseModel(
      id: 'ex-006', name: 'Bicep Curl', target: 'biceps', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Ayakta dik durun, her iki elde birer dumbbell tutun.', 'Dirseklerinizi sabit tutarak omuz hizasına kaldırın.', 'Bicepi sıkıştırın ve yavaşça indirin.'], 'en': ['Stand upright with a dumbbell in each hand.', 'Curl up to shoulder height keeping elbows fixed.', 'Squeeze the biceps and lower slowly.']},
      synergists: ['forearms', 'brachialis'],
      alternativeExerciseIds: ['ex-016', 'ex-033'],
    ),
    ExerciseModel(
      id: 'ex-007', name: 'Tricep Pushdown', target: 'triceps', equipment: 'cable',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Kablo makinesinin önünde durun.', 'Barı omuz genişliğinde kavrayın.', 'Dirseklerinizi gövdenize yapıştırın.', 'Barı aşağı doğru itin, kolları tam uzatın.'], 'en': ['Stand in front of the cable machine.', 'Grip the bar shoulder-width.', 'Pin elbows to your sides.', 'Push the bar down, fully extending arms.']},
      synergists: ['delts'],
    ),
    ExerciseModel(
      id: 'ex-008', name: 'Leg Press', target: 'quadriceps', equipment: 'leverage machine',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Makineye oturun, ayaklarınızı platforma yerleştirin.', 'Dizlerinizi 90 dereceye kadar bükün.', 'Topuklarınızla iterek başlangıç pozisyonuna dönün.'], 'en': ['Sit in the machine, place feet on the platform.', 'Bend knees to 90 degrees.', 'Press through heels to return.']},
      synergists: ['glutes', 'hamstrings', 'calves'],
    ),
    ExerciseModel(
      id: 'ex-009', name: 'Plank', target: 'abs', equipment: 'body weight',
      exerciseType: 'İzometrik',
      instructions: {'tr': ['Yüzüstü pozisyonda dirseklerinizi omuzlarınızın altına yerleştirin.', 'Vücudunuzu düz bir çizgi halinde tutun.', 'Karın kaslarınızı sıkın.', 'Pozisyonu koruyun.'], 'en': ['Place elbows under shoulders in prone position.', 'Keep your body in a straight line.', 'Engage your abs.', 'Hold the position.']},
      synergists: ['delts', 'glutes'],
    ),
    ExerciseModel(
      id: 'ex-010', name: 'Pull Up', target: 'lats', equipment: 'body weight',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Barfikse geniş tutuşla asılın.', 'Kürek kemiklerinizi birbirine yaklaştırarak çenenizi barın üstüne çekin.', 'Kontrollü inin.'], 'en': ['Hang from a bar with a wide grip.', 'Pull your chin above the bar by squeezing shoulder blades.', 'Lower with control.']},
      synergists: ['biceps', 'core'],
    ),
    ExerciseModel(
      id: 'ex-011', name: 'Incline Bench Press', target: 'pectorals', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Bench\'i 30-45 derece eğime alın.', 'Barı göğsünüzün üst kısmına indirin.', 'Kontrollü şekilde yukarı itin.'], 'en': ['Set the bench to 30-45 degrees.', 'Lower the bar to your upper chest.', 'Press up in a controlled manner.']},
      synergists: ['delts', 'triceps'],
    ),
    ExerciseModel(
      id: 'ex-012', name: 'Front Squat', target: 'quadriceps', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Barı ön deltoidlerinize yerleştirin.', 'Dik bir gövde ile çömelin.', 'Topuklardan iterek kalkın.'], 'en': ['Rack the bar on front delts.', 'Squat with an upright torso.', 'Drive through heels to stand.']},
      synergists: ['core', 'glutes'],
    ),
    ExerciseModel(
      id: 'ex-013', name: 'Bent Over Row', target: 'lats', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Öne eğilin, sırtınız yere paralele yakın.', 'Barı göbeğinize doğru çekin.', 'Kürek kemiklerini sıkıştırın.'], 'en': ['Bend forward, back near parallel to floor.', 'Pull the bar to your navel.', 'Squeeze shoulder blades.']},
      synergists: ['biceps', 'rear_delts'],
    ),
    ExerciseModel(
      id: 'ex-014', name: 'Lateral Raise', target: 'delts', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Ayakta dik durun, dumbbell\'ları yanlarda tutun.', 'Kollarınızı omuz hizasına kadar yana kaldırın.', 'Kontrollü indirin.'], 'en': ['Stand upright with dumbbells at sides.', 'Raise arms laterally to shoulder height.', 'Lower with control.']},
      synergists: ['traps'],
    ),
    ExerciseModel(
      id: 'ex-015', name: 'Cable Fly', target: 'pectorals', equipment: 'cable',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Kablo makinesinin ortasında durun.', 'Kollarınızı yana açık pozisyonda başlayın.', 'Göğsünüzün önünde birleştirin.'], 'en': ['Stand in the center of cable station.', 'Start with arms wide open.', 'Bring hands together in front of chest.']},
      synergists: ['front_delts'],
    ),
    ExerciseModel(
      id: 'ex-016', name: 'Hammer Curl', target: 'biceps', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Dumbbell\'ları nötr tutuşla tutun.', 'Dirseklerinizi sabit tutarak yukarı kaldırın.', 'Brachialis ve ön kola odaklanın.'], 'en': ['Hold dumbbells with neutral grip.', 'Curl up keeping elbows fixed.', 'Focus on brachialis and forearms.']},
      synergists: ['forearms', 'brachialis'],
    ),
    ExerciseModel(
      id: 'ex-017', name: 'Skull Crusher', target: 'triceps', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Sırt üstü bench\'e uzanın.', 'EZ barı dar tutuşla kavrayın.', 'Barı alnınıza doğru indirin.', 'Tricepsleri sıkarak yukarı itin.'], 'en': ['Lie flat on a bench.', 'Grip the EZ bar narrow.', 'Lower the bar toward your forehead.', 'Press up squeezing triceps.']},
      synergists: ['pectorals', 'delts'],
    ),
    ExerciseModel(
      id: 'ex-018', name: 'Leg Extension', target: 'quadriceps', equipment: 'leverage machine',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Makineye oturun, pedi ayak bileklerinize ayarlayın.', 'Bacaklarınızı tam uzatın ve quadricepsleri sıkın.', 'Kontrollü indirin.'], 'en': ['Sit in the machine, adjust pad on ankles.', 'Extend legs fully and squeeze quads.', 'Lower with control.']},
      synergists: [],
    ),
    ExerciseModel(
      id: 'ex-019', name: 'Leg Curl', target: 'hamstrings', equipment: 'leverage machine',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Yüzüstü leg curl makinesine uzanın.', 'Topuklarınızı kalçanıza doğru çekin.', 'Hamstringleri sıkıştırın ve yavaşça bırakın.'], 'en': ['Lie prone on the leg curl machine.', 'Curl heels toward glutes.', 'Squeeze hamstrings and release slowly.']},
      synergists: ['calves'],
    ),
    ExerciseModel(
      id: 'ex-020', name: 'Calf Raise', target: 'calves', equipment: 'leverage machine',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Ayak parmaklarınızın ön kısmıyla platforma basın.', 'Topuklarınızı olabildiğince yukarı kaldırın.', 'Üst noktada bekleyin ve kontrollü indirin.'], 'en': ['Stand on the ball of your feet on the platform.', 'Raise heels as high as possible.', 'Pause at top and lower with control.']},
      synergists: [],
    ),
    ExerciseModel(
      id: 'ex-021', name: 'Dumbbell Fly', target: 'pectorals', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Bench\'e sırt üstü uzanın.', 'Dumbbell\'ları göğsünüzün üstünde tutun.', 'Kollarınızı hafif bükük tutarak yana açın.', 'Göğüs kaslarını sıkarak kapatın.'], 'en': ['Lie flat on a bench.', 'Hold dumbbells above your chest.', 'Open arms wide with slight bend.', 'Squeeze chest to close.']},
      synergists: ['front_delts'],
    ),
    ExerciseModel(
      id: 'ex-022', name: 'T-Bar Row', target: 'lats', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['T-bar row aparatına eğilin.', 'V-tutamağı kavrayın.', 'Ağırlığı göğsünüze doğru çekin.', 'Kürek kemiklerini sıkıştırın.'], 'en': ['Lean into the T-bar apparatus.', 'Grip the V-handle.', 'Pull the weight toward your chest.', 'Squeeze shoulder blades.']},
      synergists: ['biceps', 'rear_delts'],
    ),
    ExerciseModel(
      id: 'ex-023', name: 'Arnold Press', target: 'delts', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Dumbbell\'ları göğüs hizasında, avuç içleri size bakacak şekilde tutun.', 'Yukarı iterken bileklerinizi döndürün.', 'Tepe noktasında avuç içleri öne baksın.'], 'en': ['Hold dumbbells at chest level, palms facing you.', 'Rotate wrists as you press up.', 'At the top, palms face forward.']},
      synergists: ['triceps', 'traps'],
    ),
    ExerciseModel(
      id: 'ex-024', name: 'Face Pull', target: 'rear_delts', equipment: 'cable',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Kablo makinesini göz hizasına ayarlayın.', 'İp tutamağı kavrayın.', 'İpi yüzünüze doğru çekin.', 'Arka deltoid ve rotator cuff kaslarına odaklanın.'], 'en': ['Set cable at eye level.', 'Grip the rope handle.', 'Pull toward your face.', 'Focus on rear delts and rotator cuff.']},
      synergists: ['traps', 'rotator_cuff'],
    ),
    ExerciseModel(
      id: 'ex-025', name: 'Dip', target: 'pectorals', equipment: 'body weight',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Paralel barlara tutunun.', 'Hafif öne eğilin.', 'Dirseklerinizi 90 dereceye kadar bükün.', 'Göğüs ve tricepsleri kullanarak yukarı itin.'], 'en': ['Grip the parallel bars.', 'Lean slightly forward.', 'Bend elbows to 90 degrees.', 'Push up using chest and triceps.']},
      synergists: ['triceps', 'front_delts'],
    ),
    ExerciseModel(
      id: 'ex-026', name: 'Chin Up', target: 'lats', equipment: 'body weight',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Barfikse supine tutuşla asılın.', 'Çenenizi barın üstüne çekin.', 'Bicep ve sırt kaslarını birlikte çalıştırın.'], 'en': ['Hang with a supinated grip.', 'Pull your chin above the bar.', 'Engage biceps and back together.']},
      synergists: ['biceps', 'rear_delts', 'core'],
    ),
    ExerciseModel(
      id: 'ex-027', name: 'Romanian Deadlift', target: 'hamstrings', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Barı kalça genişliğinde kavrayın.', 'Dizlerinizi hafif bükük tutun.', 'Kalçayı geriye iterek barı bacaklar boyunca indirin.', 'Hamstringleri hissedince geri kalkın.'], 'en': ['Grip the bar hip-width.', 'Keep knees slightly bent.', 'Hinge hips back, lowering bar along legs.', 'Stand back up when you feel the hamstrings.']},
      synergists: ['glutes', 'lower_back'],
    ),
    ExerciseModel(
      id: 'ex-028', name: 'Hip Thrust', target: 'glutes', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Sırtınızı bench\'e dayayın.', 'Barı kalça kıvrımınıza yerleştirin.', 'Topuklarınızdan iterek kalçanızı yukarı kaldırın.', 'Üst noktada glute\'ları sıkıştırın.'], 'en': ['Lean your back against a bench.', 'Place the bar on your hip crease.', 'Drive through heels to lift hips.', 'Squeeze glutes at the top.']},
      synergists: ['hamstrings', 'core'],
    ),
    ExerciseModel(
      id: 'ex-029', name: 'Russian Twist', target: 'abs', equipment: 'body weight',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Yere oturun, dizlerinizi bükün.', 'Gövdenizi hafif geriye yatırın.', 'Ellerinizi birleştirin ve gövdenizi sağa sola döndürün.'], 'en': ['Sit on the floor, bend knees.', 'Lean torso slightly back.', 'Clasp hands and rotate side to side.']},
      synergists: ['obliques', 'hip_flexors'],
    ),
    ExerciseModel(
      id: 'ex-030', name: 'Mountain Climber', target: 'abs', equipment: 'body weight',
      exerciseType: 'Kardiyo',
      instructions: {'tr': ['Plank pozisyonunda başlayın.', 'Dizlerinizi sırayla göğsünüze doğru çekin.', 'Hızlı ve ritmik hareket edin.'], 'en': ['Start in a plank position.', 'Drive knees alternately toward chest.', 'Move quickly and rhythmically.']},
      synergists: ['delts', 'quadriceps'],
    ),
    ExerciseModel(
      id: 'ex-031', name: 'Push Up', target: 'pectorals', equipment: 'body weight',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Ellerinizi omuz genişliğinde yere koyun.', 'Vücudunuzu düz tutun.', 'Göğsünüz yere değecek şekilde inin.', 'Kollarınızı iterek kalkın.'], 'en': ['Place hands shoulder-width on the floor.', 'Keep body straight.', 'Lower chest to the ground.', 'Push back up.']},
      synergists: ['triceps', 'front_delts'],
    ),
    ExerciseModel(
      id: 'ex-032', name: 'Cable Row', target: 'lats', equipment: 'cable',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Seated row makinesine oturun.', 'V-tutamağı kavrayın.', 'Göğsünüze doğru çekin, kürek kemiklerini sıkıştırın.'], 'en': ['Sit at the seated row machine.', 'Grip the V-handle.', 'Pull toward chest, squeezing shoulder blades.']},
      synergists: ['biceps'],
    ),
    ExerciseModel(
      id: 'ex-033', name: 'Preacher Curl', target: 'biceps', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Preacher bench\'e oturun, kollarınızı pede dayayın.', 'EZ barı kavrayın.', 'Barı yukarı kaldırın, bicepi sıkıştırın.'], 'en': ['Sit at the preacher bench.', 'Grip the EZ bar.', 'Curl up and squeeze the biceps.']},
      synergists: ['forearms'],
    ),
    ExerciseModel(
      id: 'ex-034', name: 'Overhead Tricep Extension', target: 'triceps', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Dumbbell\'ı iki elinizle başınızın arkasında tutun.', 'Dirseklerinizi sabit tutarak ağırlığı yukarı itin.', 'Tricepsleri sıkıştırın ve kontrollü indirin.'], 'en': ['Hold the dumbbell behind your head with both hands.', 'Press up keeping elbows fixed.', 'Squeeze triceps and lower with control.']},
      synergists: ['delts'],
    ),
    ExerciseModel(
      id: 'ex-035', name: 'Bulgarian Split Squat', target: 'quadriceps', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Bir ayağınızı arkadaki bench\'e koyun.', 'Ön bacakla derin bir lunge yapın.', 'Ön diz 90 dereceye gelene kadar inin.', 'Topuktan iterek kalkın.'], 'en': ['Place one foot on the bench behind you.', 'Perform a deep lunge with the front leg.', 'Lower until front knee is at 90 degrees.', 'Drive through heel to stand.']},
      synergists: ['glutes', 'hamstrings', 'core'],
    ),
    ExerciseModel(
      id: 'ex-036', name: 'Sumo Deadlift', target: 'glutes', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Geniş bir duruş alın, ayak uçları dışa bakacak.', 'Barı dar tutuşla kavrayın.', 'Kalçanızı geriye iterek kalkın.', 'İç bacak ve glute\'lara odaklanın.'], 'en': ['Take a wide stance, toes pointing out.', 'Grip the bar narrow.', 'Drive hips back and stand.', 'Focus on adductors and glutes.']},
      synergists: ['adductors', 'hamstrings', 'quadriceps'],
    ),
    ExerciseModel(
      id: 'ex-037', name: 'Pendlay Row', target: 'lats', equipment: 'barbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Sırtınız yere paralel olacak şekilde eğilin.', 'Barı yerden patlayıcı şekilde göğsünüze çekin.', 'Her tekrarda barı yere bırakın.'], 'en': ['Bend so your back is parallel to the floor.', 'Explosively row the bar to your chest from the floor.', 'Return the bar to the floor each rep.']},
      synergists: ['biceps', 'rear_delts'],
    ),
    ExerciseModel(
      id: 'ex-038', name: 'Rear Delt Fly', target: 'rear_delts', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Öne eğilin veya incline bench\'e yüzüstü uzanın.', 'Dumbbell\'ları yana doğru kaldırın.', 'Arka deltoidleri sıkıştırın.'], 'en': ['Bend forward or lie prone on an incline bench.', 'Raise dumbbells laterally.', 'Squeeze rear delts.']},
      synergists: ['traps', 'rhomboids'],
    ),
    ExerciseModel(
      id: 'ex-039', name: 'Hanging Leg Raise', target: 'abs', equipment: 'body weight',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Barfikse asılın.', 'Bacaklarınızı düz tutarak yere paralel olana kadar kaldırın.', 'Alt karın kaslarını sıkıştırın.', 'Sallanmadan kontrollü indirin.'], 'en': ['Hang from a bar.', 'Raise legs straight to parallel.', 'Squeeze lower abs.', 'Lower without swinging.']},
      synergists: ['hip_flexors', 'obliques'],
    ),
    ExerciseModel(
      id: 'ex-040', name: 'Goblet Squat', target: 'quadriceps', equipment: 'dumbbell',
      exerciseType: 'Kuvvet',
      instructions: {'tr': ['Dumbbell\'ı göğsünüze yakın, dikey tutun.', 'Omuz genişliğinde durun.', 'Derin squat yapın.', 'Topuktan iterek kalkın.'], 'en': ['Hold the dumbbell vertically close to your chest.', 'Stand shoulder-width.', 'Perform a deep squat.', 'Drive through heels to stand.']},
      synergists: ['glutes', 'core'],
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
