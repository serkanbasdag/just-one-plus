// ─────────────────────────────────────────────────────
// Just One+ — Featured Content Data Model
// Faz 12.1: Öne Çıkanlar (Featured Content) veri modeli.
// Supabase `featured_contents` tablosuyla senkronize.
// ─────────────────────────────────────────────────────

/// İçerik türleri — Supabase'deki `content_type` alanıyla eşleşir.
enum FeaturedContentType {
  article,
  workout,
  externalLink;

  /// DB'deki snake_case değerini enum'a çevir.
  static FeaturedContentType fromString(String value) {
    switch (value) {
      case 'article':
        return FeaturedContentType.article;
      case 'workout':
        return FeaturedContentType.workout;
      case 'external_link':
        return FeaturedContentType.externalLink;
      default:
        return FeaturedContentType.article;
    }
  }

  /// Enum'u DB'deki snake_case formatına çevir.
  String toDbString() {
    switch (this) {
      case FeaturedContentType.article:
        return 'article';
      case FeaturedContentType.workout:
        return 'workout';
      case FeaturedContentType.externalLink:
        return 'external_link';
    }
  }

  /// Kullanıcıya gösterilecek Türkçe etiket.
  String get displayLabel {
    switch (this) {
      case FeaturedContentType.article:
        return 'Makale';
      case FeaturedContentType.workout:
        return 'Antrenman';
      case FeaturedContentType.externalLink:
        return 'Video';
    }
  }
}

/// Supabase `featured_contents` tablosunun Dart modeli.
class FeaturedContent {
  final String id;
  final String title;
  final FeaturedContentType contentType;
  final String thumbnailUrl;
  final String durationText;
  final String? targetId;
  final String? externalUrl;
  final bool isActive;
  final int orderIndex;

  /// HTML makale gövdesi — Rich Text Editor çıktısı.
  /// Sadece `article` türü için dolu olması beklenir.
  final String? content;

  /// Makale kapak görseli (full-size) — thumbnail'dan bağımsız.
  /// Detay ekranında kullanılır. Null ise thumbnail_url fallback olur.
  final String? imageUrl;

  const FeaturedContent({
    required this.id,
    required this.title,
    required this.contentType,
    required this.thumbnailUrl,
    required this.durationText,
    this.targetId,
    this.externalUrl,
    required this.isActive,
    required this.orderIndex,
    this.content,
    this.imageUrl,
  });

  /// Kapak görseli URL'i — `imageUrl` varsa onu, yoksa `thumbnailUrl`'i döndürür.
  String get coverImageUrl => imageUrl ?? thumbnailUrl;

  /// Supabase JSON → FeaturedContent
  factory FeaturedContent.fromMap(Map<String, dynamic> map) {
    return FeaturedContent(
      id: map['id'] as String,
      title: map['title'] as String,
      contentType: FeaturedContentType.fromString(map['content_type'] as String),
      thumbnailUrl: map['thumbnail_url'] as String,
      durationText: map['duration_text'] as String,
      targetId: map['target_id'] as String?,
      externalUrl: map['external_url'] as String?,
      isActive: map['is_active'] as bool? ?? true,
      orderIndex: map['order_index'] as int? ?? 0,
      content: map['content'] as String?,
      imageUrl: map['image_url'] as String?,
    );
  }

  /// FeaturedContent → Supabase JSON
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content_type': contentType.toDbString(),
      'thumbnail_url': thumbnailUrl,
      'duration_text': durationText,
      'target_id': targetId,
      'external_url': externalUrl,
      'is_active': isActive,
      'order_index': orderIndex,
      'content': content,
      'image_url': imageUrl,
    };
  }

  /// Kullanıcıya gösterilecek alt başlık.
  /// Örn: "Makale • 5 dk okuma"
  String get subtitle => '${contentType.displayLabel} • $durationText';

  @override
  String toString() => 'FeaturedContent(id: $id, title: $title, type: ${contentType.toDbString()})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeaturedContent &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
