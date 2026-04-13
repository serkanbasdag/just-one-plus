// ─────────────────────────────────────────────────────
// Just One+ — Auth Controller (Riverpod)
// Supabase email/şifre auth state yönetimi.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ── Auth Durumları ──

/// Kullanıcı oturum durumu.
enum AuthStatus {
  /// Başlangıç durumu — henüz kontrol edilmedi
  initial,

  /// Oturum kontrolü/giriş devam ediyor
  loading,

  /// Kullanıcı oturum açmış
  authenticated,

  /// Kullanıcı oturum açmamış
  unauthenticated,

  /// Bir hata oluştu
  error,
}

/// Auth state — durum + hata mesajı.
class AuthState {
  final AuthStatus status;
  final String? errorMessage;
  final User? user;

  const AuthState({
    this.status = AuthStatus.initial,
    this.errorMessage,
    this.user,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? errorMessage,
    User? user,
  }) {
    return AuthState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      user: user ?? this.user,
    );
  }
}

// ── Auth Controller ──

/// Supabase auth işlemlerini yöneten StateNotifier.
class AuthController extends StateNotifier<AuthState> {
  AuthController() : super(const AuthState()) {
    _init();
  }

  final _supabase = Supabase.instance.client;

  /// Başlangıçta mevcut oturumu kontrol et.
  void _init() {
    final session = _supabase.auth.currentSession;
    if (session != null) {
      state = AuthState(
        status: AuthStatus.authenticated,
        user: _supabase.auth.currentUser,
      );
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }

    // Oturum değişikliklerini dinle
    _supabase.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      if (event == AuthChangeEvent.signedIn) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: data.session?.user,
        );
      } else if (event == AuthChangeEvent.signedOut) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    });
  }

  /// Email + şifre ile giriş yap.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      state = AuthState(
        status: AuthStatus.authenticated,
        user: response.user,
      );
    } on AuthException catch (e) {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: e.message,
      );
      rethrow;
    } catch (e) {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: 'Beklenmeyen bir hata oluştu.',
      );
      rethrow;
    }
  }

  /// Oturumu kapat.
  Future<void> logout() async {
    await _supabase.auth.signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

// ── Provider Tanımı ──

/// Global auth controller provider.
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(),
);
