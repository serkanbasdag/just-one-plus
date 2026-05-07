// ─────────────────────────────────────────────────────
// Just One+ — GoRouter Yapılandırması
// Riverpod ile rol bazlı yönlendirme (redirect guard).
// refreshListenable pattern — router instance stabil kalır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/presentation/screens/onboarding_screen.dart';
import '../features/splash/presentation/screens/splash_screen.dart';
import '../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../features/member/presentation/screens/member_home_screen.dart';
import '../features/workout/presentation/screens/active_workout_screen.dart';
import '../features/workout/presentation/screens/exercise_library_screen.dart';
import '../features/workout/presentation/screens/create_workout_screen.dart';
import '../features/workout/presentation/screens/my_workouts_screen.dart';
import '../features/workout/presentation/screens/favorites_screen.dart';

import '../features/workout/presentation/screens/workout_session_screen.dart';
import '../features/workout/presentation/screens/workout_summary_screen.dart';
import '../features/workout/presentation/screens/activity_log_screen.dart';
import '../features/workout/presentation/screens/assigned_workouts_screen.dart';
import '../features/workout/presentation/screens/workout_detail_screen.dart';
import '../features/workout/domain/models/workout_session_model.dart';
import '../features/home/presentation/screens/streak_screen.dart';
import '../features/home/presentation/screens/quests_screen.dart';
import '../features/home/presentation/screens/ranking_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/profile/presentation/screens/membership_screen.dart';
import '../features/profile/presentation/screens/measurement_dashboard_screen.dart';
import '../features/profile/presentation/screens/measurement_add_screen.dart';
import '../features/health/presentation/screens/water_screen.dart';
import '../features/health/presentation/screens/water_report_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/settings/presentation/screens/privacy_screen.dart';
import '../features/home/presentation/screens/article_detail_screen.dart';
import '../features/timer/presentation/screens/just_timer_screen.dart';
import '../features/timer/presentation/screens/amrap_setup_screen.dart';
import '../features/timer/presentation/screens/tabata_setup_screen.dart';
import '../features/timer/presentation/screens/emom_setup_screen.dart';
import '../features/timer/presentation/screens/for_time_setup_screen.dart';
import '../features/timer/presentation/screens/active_timer_screen.dart';
import '../features/timer/presentation/screens/timer_history_screen.dart';
import '../features/timer/domain/models/timer_config.dart';

/// Route sabitleri — Sihirli string kullanımını önler.
/// Yeni ekranlar eklendikçe buraya eklenir.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String trainerDashboard = '/trainer-dashboard';
  static const String memberHome = '/member-home';
  static const String workouts = '/workouts';
  static const String workoutDetail = '/workout-detail';
  static const String community = '/community';
  static const String profile = '/profile';
  static const String subscription = '/subscription';
  static const String paywall = '/subscription/paywall';
  static const String settings = '/settings';
  static const String privacy = '/settings/privacy';
  static const String activeWorkout = '/active-workout';
  static const String exerciseLibrary = '/exercise-library';
  static const String createWorkout = '/create-workout';
  static const String myWorkouts = '/my-workouts';
  static const String favorites = '/favorites';
  static const String workoutSession = '/workout-session';
  static const String workoutSummary = '/workout-summary';
  static const String activityLog = '/activity-log';
  static const String streak = '/streak';
  static const String quests = '/quests';
  static const String ranking = '/ranking';
  static const String membership = '/membership';
  static const String reports = '/reports';
  static const String measurements = '/measurements';
  static const String measurementsAdd = '/measurements/add';
  static const String water = '/water';
  static const String waterReport = '/water/report';
  static const String assignedWorkouts = '/assigned-workouts';
  static const String articleDetail = '/article-detail';
  static const String justTimer = '/just-timer';
  static const String timerSetupAmrap = '/timer-setup-amrap';
  static const String timerSetupTabata = '/timer-setup-tabata';
  static const String timerSetupEmom = '/timer-setup-emom';
  static const String timerSetupForTime = '/timer-setup-for-time';
  static const String activeTimer = '/active-timer';
  static const String timerHistory = '/timer-history';
}

// ── Auth State → ChangeNotifier köprüsü ──

/// GoRouter'ın `refreshListenable`'ı için Riverpod auth state'ini
/// dinleyen ChangeNotifier. Router instance'ı stabil kalır,
/// sadece redirect mantığı yeniden çalışır.
class _AuthRouterNotifier extends ChangeNotifier {
  final Ref _ref;
  late AuthState _authState;

  _AuthRouterNotifier(this._ref) {
    _authState = _ref.read(authControllerProvider);
    _ref.listen<AuthState>(authControllerProvider, (_, next) {
      _authState = next;
      notifyListeners();
    });
  }

  AuthState get state => _authState;
}

/// Router notifier provider — tek instance.
final _authRouterNotifierProvider = Provider<_AuthRouterNotifier>((ref) {
  return _AuthRouterNotifier(ref);
});

/// GoRouter provider — Riverpod ile auth state'i dinler.
/// Auth durumuna göre otomatik yönlendirme yapar.
final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.read(_authRouterNotifierProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    refreshListenable: notifier,

    // ── Auth Redirect Guard ──
    redirect: (context, state) {
      final authState = notifier.state;
      final isAuthenticated = authState.status == AuthStatus.authenticated;
      final currentPath = state.matchedLocation;

      // Splash ekranına müdahale etme — kendi navigasyonunu yönetir
      if (currentPath == AppRoutes.splash) {
        return null;
      }

      // Giriş yapılmışsa → rolüne göre yönlendir
      if (isAuthenticated) {
        // Onboarding veya login sayfasındaysa → rol bazlı dashboard'a yönlendir
        if (currentPath == AppRoutes.onboarding ||
            currentPath == AppRoutes.login) {
          if (authState.role == 'trainer') {
            return AppRoutes.trainerDashboard;
          } else if (authState.role == 'member') {
            return AppRoutes.memberHome;
          }
        }
        return null; // Zaten doğru yerdeyse dokunma
      }

      // Giriş yapılmamışsa → korumalı sayfalara erişimi engelle
      final publicRoutes = [
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.register,
      ];

      if (!publicRoutes.contains(currentPath)) {
        return AppRoutes.onboarding;
      }

      return null; // Public route'taysa dokunma
    },

    routes: [
      // ── Splash — Uygulama başlangıç & Auth kontrol ekranı ──
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // ── Onboarding — Login ekranı ──
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // ── Trainer Dashboard ──
      GoRoute(
        path: AppRoutes.trainerDashboard,
        name: 'trainer-dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),

      // ── Member Home ──
      GoRoute(
        path: AppRoutes.memberHome,
        name: 'member-home',
        builder: (context, state) => const MemberHomeScreen(),
      ),

      // ── Active Workout ──
      GoRoute(
        path: AppRoutes.activeWorkout,
        name: 'active-workout',
        builder: (context, state) => const ActiveWorkoutScreen(),
      ),

      // ── Exercise Library ──
      GoRoute(
        path: AppRoutes.exerciseLibrary,
        name: 'exercise-library',
        builder: (context, state) => const ExerciseLibraryScreen(),
      ),

      // ── Create Workout ──
      GoRoute(
        path: AppRoutes.createWorkout,
        name: 'create-workout',
        builder: (context, state) => const CreateWorkoutScreen(),
      ),

      // ── My Workouts ──
      GoRoute(
        path: AppRoutes.myWorkouts,
        name: 'my-workouts',
        builder: (context, state) => const MyWorkoutsScreen(),
      ),

      // ── Favorites ──
      GoRoute(
        path: AppRoutes.favorites,
        name: 'favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),

      // ── Workout Session (Master Player) ──
      GoRoute(
        path: AppRoutes.workoutSession,
        name: 'workout-session',
        builder: (context, state) {
          final workout = state.extra as WorkoutSessionModel;
          return WorkoutSessionScreen(workout: workout);
        },
      ),

      // ── Workout Summary (Post-Workout Özet) ──
      GoRoute(
        path: AppRoutes.workoutSummary,
        name: 'workout-summary',
        builder: (context, state) {
          final data = state.extra as WorkoutSummaryData;
          return WorkoutSummaryScreen(data: data);
        },
      ),

      // ── Workout Detail (Map extra ile) ──
      GoRoute(
        path: AppRoutes.workoutDetail,
        name: 'workout-detail',
        builder: (context, state) {
          final workout = state.extra as Map<String, dynamic>;
          return WorkoutDetailScreen(workout: workout);
        },
      ),

      // ── Assigned Workouts (Bana Özel Atananlar) ──
      GoRoute(
        path: AppRoutes.assignedWorkouts,
        name: 'assigned-workouts',
        builder: (context, state) => const AssignedWorkoutsScreen(),
      ),

      // ── Activity Log ──
      GoRoute(
        path: AppRoutes.activityLog,
        name: 'activity-log',
        builder: (context, state) => const ActivityLogScreen(),
      ),

      // ── Streak ──
      GoRoute(
        path: AppRoutes.streak,
        name: 'streak',
        builder: (context, state) => const StreakScreen(),
      ),

      // ── Quests ──
      GoRoute(
        path: AppRoutes.quests,
        name: 'quests',
        builder: (context, state) => const QuestsScreen(),
      ),

      // ── Ranking ──
      GoRoute(
        path: AppRoutes.ranking,
        name: 'ranking',
        builder: (context, state) => const RankingScreen(),
      ),

      // ── Profile ──
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // ── Membership ──
      GoRoute(
        path: AppRoutes.membership,
        name: 'membership',
        builder: (context, state) => const MembershipScreen(),
      ),

      // ── Settings (Ayarlar) ──
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),

      // ── Privacy (Hesap Gizliliği) ──
      GoRoute(
        path: AppRoutes.privacy,
        name: 'privacy',
        builder: (context, state) => const PrivacyScreen(),
      ),

      // ── Reports ──
      GoRoute(
        path: AppRoutes.reports,
        name: 'reports',
        builder: (context, state) => const Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: Text('Raporlarım — Yakında',
                style: TextStyle(color: Colors.white)),
          ),
        ),
      ),

      // ── Measurements Dashboard ──
      GoRoute(
        path: AppRoutes.measurements,
        name: 'measurements',
        builder: (context, state) => const MeasurementDashboardScreen(),
      ),

      // ── Measurements Add (Form) ──
      GoRoute(
        path: AppRoutes.measurementsAdd,
        name: 'measurements-add',
        builder: (context, state) => const MeasurementAddScreen(),
      ),

      // ── Water Screen (Su Tüketimi) ──
      GoRoute(
        path: AppRoutes.water,
        name: 'water',
        builder: (context, state) => const WaterScreen(),
      ),

      // ── Water Report (Su Analiz Dashboard) ──
      GoRoute(
        path: AppRoutes.waterReport,
        name: 'water-report',
        builder: (context, state) => const WaterReportScreen(),
      ),

      // ── Article Detail (Makale Okuma — Placeholder) ──
      GoRoute(
        path: AppRoutes.articleDetail,
        name: 'article-detail',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return ArticleDetailScreen(
            articleId: data['id'] as String,
            articleTitle: data['title'] as String,
          );
        },
      ),

      // ── Auth Route'ları (Placeholder) ──
      GoRoute(
        path: AppRoutes.justTimer,
        name: 'just-timer',
        builder: (context, state) => const JustTimerScreen(),
      ),
      GoRoute(
        path: AppRoutes.timerSetupAmrap,
        name: 'timer-setup-amrap',
        builder: (context, state) => const AmrapSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.timerSetupTabata,
        name: 'timer-setup-tabata',
        builder: (context, state) => const TabataSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.timerSetupEmom,
        name: 'timer-setup-emom',
        builder: (context, state) => const EmomSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.timerSetupForTime,
        name: 'timer-setup-for-time',
        builder: (context, state) => const ForTimeSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.activeTimer,
        name: 'active-timer',
        builder: (context, state) {
          final config = state.extra as TimerConfig;
          return ActiveTimerScreen(config: config);
        },
      ),
      GoRoute(
        path: AppRoutes.timerHistory,
        name: 'timer-history',
        builder: (context, state) {
          final modeStr = state.uri.queryParameters['mode'];
          return TimerHistoryScreen(initialMode: modeStr);
        },
      ),

      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('Giriş Ekranı — Yakında')),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('Kayıt Ekranı — Yakında')),
        ),
      ),
    ],
  );
});
