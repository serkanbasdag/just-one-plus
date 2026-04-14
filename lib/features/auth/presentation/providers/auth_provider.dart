// ─────────────────────────────────────────────────────
// Just One+ — Auth Controller (Riverpod)
// Mock login ile rol bazlı yönlendirme testi.
// Supabase entegrasyonu ileride aktif edilecek.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Auth state — durum + kullanıcı rolü + hata mesajı.
class AuthState {
  final AuthStatus status;
  final String? errorMessage;
  final String? role; // 'trainer' veya 'member'
  final String? email;

  const AuthState({
    this.status = AuthStatus.initial,
    this.errorMessage,
    this.role,
    this.email,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? errorMessage,
    String? role,
    String? email,
  }) {
    return AuthState(
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      role: role ?? this.role,
      email: email ?? this.email,
    );
  }
}

// ── Auth Controller ──

/// Mock auth işlemlerini yöneten StateNotifier.
/// Test aşamasında Supabase yerine sabit kimlik bilgileri kullanılır.
class AuthController extends StateNotifier<AuthState> {
  AuthController() : super(const AuthState(status: AuthStatus.unauthenticated));

  /// Email + şifre ile mock giriş yap.
  ///
  /// Test kullanıcıları:
  /// - trainer@test.com / 123456 → role: trainer
  /// - member@test.com / 123456 → role: member
  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading);

    // Gerçekçi bir gecikme simüle et
    await Future.delayed(const Duration(milliseconds: 600));

    // ── Mock kullanıcı doğrulama ──
    if (email == 'trainer@test.com' && password == '123456') {
      state = AuthState(
        status: AuthStatus.authenticated,
        role: 'trainer',
        email: email,
      );
    } else if (email == 'member@test.com' && password == '123456') {
      state = AuthState(
        status: AuthStatus.authenticated,
        role: 'member',
        email: email,
      );
    } else {
      state = const AuthState(
        status: AuthStatus.error,
        errorMessage: 'Hatalı e-posta veya şifre.',
      );
      throw Exception('Hatalı e-posta veya şifre.');
    }
  }

  /// Oturumu kapat.
  Future<void> logout() async {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

// ── Provider Tanımı ──

/// Global auth controller provider.
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(),
);
