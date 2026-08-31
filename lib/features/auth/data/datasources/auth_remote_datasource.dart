// ─────────────────────────────────────────────────────
// Just One+ — Auth Remote DataSource
// Supabase Auth API ile doğrudan iletişim katmanı.
// signUp, OTP verify, signIn, resend, signOut işlemleri.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase Auth API'ye doğrudan erişim sağlayan DataSource.
///
/// Tüm auth işlemleri (kayıt, OTP, giriş, çıkış) bu sınıf
/// üzerinden gerçekleştirilir. Repository katmanı bu sınıfı kullanır.
class AuthRemoteDataSource {
  final SupabaseClient _client;

  AuthRemoteDataSource(this._client);

  // ── E-posta Durumu Kontrolü (RPC) ──

  /// Kayıt öncesi e-postanın durumunu kontrol eder.
  /// Supabase'deki `check_email_verified_status` SECURITY DEFINER RPC'sini çağırır.
  ///
  /// Dönüş değerleri:
  ///   'not_found'  → E-posta kayıtlı değil (yeni kayıt yapılabilir)
  ///   'unverified' → Kayıtlı ama henüz doğrulanmamış (OTP tekrar gönderilebilir)
  ///   'verified'   → Kayıtlı ve doğrulanmış (giriş yapmalı)
  Future<String> checkEmailVerifiedStatus(String email) async {
    try {
      final result = await _client.rpc(
        'check_email_verified_status',
        params: {'email_to_check': email.trim().toLowerCase()},
      );
      // GÜVENLİK: E-posta adresi sadece debug modda loglanır
      if (kDebugMode) debugPrint('📧 Email durum kontrolü ($email): $result');
      return (result as String?) ?? 'not_found';
    } catch (e) {
      debugPrint('⚠️ Email durum kontrol hatası: $e');
      // Hata durumunda güvenli tarafta kal — kayda izin ver
      // (signUp kendi hatasını yönetecek)
      return 'not_found';
    }
  }

  // ── Kayıt (Sign Up + OTP Email Gönderimi) ──

  /// Email ve şifre ile yeni kullanıcı kaydı oluşturur.
  /// Supabase otomatik olarak OTP email gönderir.
  ///
  /// Başarılı → [AuthResponse] döner (session null olabilir — OTP bekleniyor).
  /// Hata → Exception fırlatır.
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
      );
      if (kDebugMode) debugPrint('📧 OTP gönderildi: $email');
      return response;
    } catch (e) {
      debugPrint('❌ SignUp hatası: $e');
      rethrow;
    }
  }

  // ── OTP Doğrulama ──

  /// 6 haneli OTP kodunu doğrular.
  /// Başarılı doğrulama → kullanıcı oturumu açılır.
  Future<AuthResponse> verifyOTP({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.signup,
      );
      debugPrint('✅ OTP doğrulandı: $email');
      return response;
    } catch (e) {
      debugPrint('❌ OTP doğrulama hatası: $e');
      rethrow;
    }
  }

  // ── OTP Yeniden Gönderme ──

  /// OTP kodunu yeniden gönderir.
  /// Geri sayım süresi (60 sn) dolmadan çağrılmamalıdır.
  Future<void> resendOTP({required String email}) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email,
      );
      debugPrint('🔄 OTP yeniden gönderildi: $email');
    } catch (e) {
      debugPrint('❌ OTP resend hatası: $e');
      rethrow;
    }
  }

  // ── Giriş (Email + Şifre) ──

  /// Mevcut kullanıcı girişi — email ve şifre ile.
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (kDebugMode) debugPrint('🔑 Giriş başarılı: $email');
      return response;
    } catch (e) {
      debugPrint('❌ Giriş hatası: $e');
      rethrow;
    }
  }

  // ── Çıkış ──

  /// Mevcut oturumu kapatır.
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      debugPrint('👋 Oturum kapatıldı');
    } catch (e) {
      debugPrint('❌ Çıkış hatası: $e');
      rethrow;
    }
  }

  // ── Şifre Sıfırlama ──

  /// Şifre sıfırlama OTP e-postası gönderir.
  Future<void> resetPasswordForEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      if (kDebugMode) debugPrint('📧 Recovery OTP gönderildi: $email');
    } catch (e) {
      debugPrint('❌ Recovery OTP gönderim hatası: $e');
      rethrow;
    }
  }

  /// Recovery OTP kodunu doğrular (8 haneli).
  /// Başarılıysa session açılır → şifre güncellenebilir.
  Future<AuthResponse> verifyRecoveryOTP({
    required String email,
    required String token,
  }) async {
    try {
      final response = await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );
      debugPrint('✅ Recovery OTP doğrulandı: $email');
      return response;
    } catch (e) {
      debugPrint('❌ Recovery OTP doğrulama hatası: $e');
      rethrow;
    }
  }

  /// Mevcut oturumdaki kullanıcının şifresini günceller.
  /// Recovery OTP doğrulaması sonrası çağrılır.
  Future<UserResponse> updatePassword(String newPassword) async {
    try {
      final response = await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      debugPrint('✅ Şifre güncellendi');
      return response;
    } catch (e) {
      debugPrint('❌ Şifre güncelleme hatası: $e');
      rethrow;
    }
  }

  // ── Yardımcılar ──

  /// Mevcut kullanıcıyı döndürür (null = giriş yapılmamış).
  User? get currentUser => _client.auth.currentUser;

  /// Mevcut oturumu döndürür.
  Session? get currentSession => _client.auth.currentSession;
}
