// ─────────────────────────────────────────────────────
// Just One+ — Community Event Model
// community_events tablosunun Dart karşılığı.
// ─────────────────────────────────────────────────────

class EventModel {
  final String id;
  final String title;
  final String description;
  final DateTime eventDate;
  final String location;
  final String? locationUrl;
  final int? maxCapacity;
  final int currentAttendees;
  final String? imageUrl;
  final bool isActive;
  /// Etkinlik süresi (dakika). Supabase default: 60.
  final int durationMinutes;

  const EventModel({
    required this.id,
    required this.title,
    required this.description,
    required this.eventDate,
    required this.location,
    this.locationUrl,
    this.maxCapacity,
    required this.currentAttendees,
    this.imageUrl,
    required this.isActive,
    this.durationMinutes = 60,
  });

  /// Supabase JSON → EventModel
  factory EventModel.fromJson(Map<String, dynamic> json) {
    // max_capacity: null veya 0 → sınırsız kontenjan
    final rawCapacity = json['max_capacity'] as int?;

    // ── Timezone-safe DateTime parse ──
    // Supabase timestamptz sütunları ISO8601+offset döner ("2026-08-15T15:15:00+00:00").
    // DateTime.parse() bu formatı doğru şekilde UTC olarak parse eder.
    // Güvenlik katmanı: Eğer offset yoksa (eski veri), .toUtc() ek kaymayı önler.
    final parsedDate = DateTime.parse(json['event_date'] as String).toUtc();

    return EventModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      eventDate: parsedDate,
      location: json['location'] as String? ?? '',
      locationUrl: json['location_url'] as String?,
      maxCapacity: (rawCapacity == null || rawCapacity == 0) ? null : rawCapacity,
      currentAttendees: json['current_attendees'] as int? ?? 0,
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      durationMinutes: json['duration_minutes'] as int? ?? 60,
    );
  }

  /// Sınırsız kontenjan mı? (max_capacity null veya 0)
  bool get isUnlimited => maxCapacity == null;

  /// Kapasite dolu mu? Sınırsız ise asla dolu değildir.
  bool get isFull => isUnlimited ? false : currentAttendees >= maxCapacity!;

  /// Doluluk oranı (0.0 - 1.0). Sınırsız ise 0.0 döner.
  double get capacityRatio =>
      isUnlimited ? 0.0 : (currentAttendees / maxCapacity!).clamp(0.0, 1.0);

  /// Etkinliğin bitiş zamanı (UTC): eventDate + durationMinutes.
  DateTime get endDate =>
      eventDate.add(Duration(minutes: durationMinutes));

  /// Etkinlik şu an devam ediyor mu?
  /// now >= eventDate VE now < endDate ise true.
  bool get isOngoing {
    final now = DateTime.now().toUtc();
    return !now.isBefore(eventDate) && now.isBefore(endDate);
  }

  /// Etkinlik geçmişte mi? (süresi tamamen dolmuş)
  /// now >= endDate ise true.
  bool get isPast {
    final now = DateTime.now().toUtc();
    return !now.isBefore(endDate);
  }

  /// Etkinlik henüz başlamamış mı?
  bool get isUpcoming {
    final now = DateTime.now().toUtc();
    return now.isBefore(eventDate);
  }

  /// Optimistic UI Update için copyWith
  EventModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? eventDate,
    String? location,
    String? locationUrl,
    int? maxCapacity,
    bool clearMaxCapacity = false,
    int? currentAttendees,
    String? imageUrl,
    bool? isActive,
    int? durationMinutes,
  }) {
    return EventModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      eventDate: eventDate ?? this.eventDate,
      location: location ?? this.location,
      locationUrl: locationUrl ?? this.locationUrl,
      maxCapacity: clearMaxCapacity ? null : (maxCapacity ?? this.maxCapacity),
      currentAttendees: currentAttendees ?? this.currentAttendees,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }
}
