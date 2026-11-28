/// Null-safe model: every field is read defensively.
class Anime {
  final String id;
  final String title;
  final String rating; // Kitsu sends averageRating as a String ("82.05")
  final int? episodeCount; // a number
  final String description;
  final String? imageUrl;

  const Anime({
    required this.id,
    required this.title,
    required this.rating,
    required this.episodeCount,
    required this.description,
    required this.imageUrl,
  });

  factory Anime.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] is Map
        ? Map<String, dynamic>.from(json['attributes'] as Map)
        : <String, dynamic>{};

    final poster = attrs['posterImage'];
    final synopsis = attrs['synopsis'];
    final rating = attrs['averageRating'];
    final title = attrs['canonicalTitle'];

    final cleanSynopsis = synopsis is String ? synopsis.trim() : '';
    final cleanRating = rating is String && rating.trim().isNotEmpty ? rating.trim() : 'N/A';
    final cleanTitle = title is String && title.trim().isNotEmpty ? title.trim() : 'Untitled';

    return Anime(
      id: json['id']?.toString() ?? '',
      title: cleanTitle,
      rating: cleanRating,
      episodeCount: attrs['episodeCount'] is num ? (attrs['episodeCount'] as num).toInt() : null,
      description: cleanSynopsis.isEmpty ? 'No description' : cleanSynopsis,
      imageUrl: poster is Map && poster['small'] is String ? poster['small'] as String : null,
    );
  }
}