// ─────────────────────────────────────────────────────
// Just One+ — User Profile Model
// `profiles` tablosundan çekilen kullanıcı profil bilgileri.
//
// Ayrı dosyaya çıkarıldı: model ↔ repository ayrımı.
// ─────────────────────────────────────────────────────

/// Kullanıcı profil bilgilerini temsil eder.
/// `profiles` tablosundan çekilir.
class UserProfile {
  final String id;
  final String firstName;
  final String lastName;
  final String? gender;
  final DateTime? dateOfBirth;
  final String? avatarUrl;
  final bool isPrivacyEnabled;
  final bool isBetaTester;

  // ── Üyelik & İletişim Alanları ──
  final String? phoneNumber;
  final bool allowCalls;
  final bool allowSms;
  final bool allowEmail;
  final String membershipType;       // 'digital' veya 'club'
  final DateTime? membershipEndDate;
  final DateTime? createdAt;         // Üyelik başlangıç tarihi olarak kullanılır

  // ── Birim Tercihleri ──
  final String weightUnit;           // 'kg' veya 'lbs'
  final String distanceUnit;         // 'km' veya 'mi'

  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.gender,
    this.dateOfBirth,
    this.avatarUrl,
    this.isPrivacyEnabled = false,
    this.isBetaTester = false,
    this.phoneNumber,
    this.allowCalls = false,
    this.allowSms = false,
    this.allowEmail = false,
    this.membershipType = 'digital',
    this.membershipEndDate,
    this.createdAt,
    this.weightUnit = 'kg',
    this.distanceUnit = 'km',
  });

  /// Tam ad.
  String get fullName => '$firstName $lastName'.trim();

  /// Baş harfler (avatar için).
  String get initials {
    final f = firstName.isNotEmpty ? firstName[0].toUpperCase() : '';
    final l = lastName.isNotEmpty ? lastName[0].toUpperCase() : '';
    return '$f$l';
  }

  /// Kısa ID (ilk 8 karakter).
  String get shortId => id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();

  /// Dijital üye mi?
  bool get isDigitalMember => membershipType == 'digital';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      gender: json['gender'] as String?,
      dateOfBirth: json['date_of_birth'] != null
          ? DateTime.tryParse(json['date_of_birth'] as String)
          : null,
      avatarUrl: json['avatar_url'] as String?,
      isPrivacyEnabled: json['is_privacy_enabled'] as bool? ?? false,
      isBetaTester: json['is_beta_tester'] as bool? ?? false,
      phoneNumber: json['phone_number'] as String?,
      allowCalls: json['allow_calls'] as bool? ?? false,
      allowSms: json['allow_sms'] as bool? ?? false,
      allowEmail: json['allow_email'] as bool? ?? false,
      membershipType: json['membership_type'] as String? ?? 'digital',
      membershipEndDate: json['membership_end_date'] != null
          ? DateTime.tryParse(json['membership_end_date'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      weightUnit: json['weight_unit'] as String? ?? 'kg',
      distanceUnit: json['distance_unit'] as String? ?? 'km',
    );
  }

  /// Ağırlık birimi imperial mi?
  bool get isImperialWeight => weightUnit == 'lbs';

  /// Mesafe birimi imperial mi?
  bool get isImperialDistance => distanceUnit == 'mi';

  /// Placeholder profil — veri yüklenemediğinde.
  static const placeholder = UserProfile(
    id: '--------',
    firstName: 'Kullanıcı',
    lastName: '',
    membershipType: 'digital',
    weightUnit: 'kg',
    distanceUnit: 'km',
  );
}
