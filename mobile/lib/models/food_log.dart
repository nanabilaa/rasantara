import '../core/config.dart';

class FoodLog {
  final int id;
  final String foodName;
  final String? placeName;
  final String? eatenAt;
  final double rating;
  final String? review;
  final bool hasPhoto;
  final String visibility;
  final String authorName;
  final String authorUsername;

  FoodLog({
    required this.id,
    required this.foodName,
    this.placeName,
    this.eatenAt,
    required this.rating,
    this.review,
    required this.hasPhoto,
    required this.visibility,
    required this.authorName,
    required this.authorUsername,
  });

  factory FoodLog.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    return FoodLog(
      id: json['id'] as int,
      foodName: json['food_name']?.toString() ?? '',
      placeName: json['place_name']?.toString(),
      eatenAt: json['eaten_at']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      review: json['review']?.toString(),
      hasPhoto: json['photo_url'] != null,
      visibility: json['visibility']?.toString() ?? 'public',
      authorName: user?['name']?.toString() ?? 'Pengguna',
      authorUsername: user?['username']?.toString() ?? '',
    );
  }

  // Backend membangun photo_url dari APP_URL (localhost), yang tidak bisa
  // dijangkau emulator. Jadi alamat foto dibuat sendiri dari baseUrl.
  String? get photoUrl =>
      hasPhoto ? '${AppConfig.baseUrl}/food-logs/$id/photo' : null;

  String get eatenAtLabel {
    final d = DateTime.tryParse(eatenAt ?? '');
    if (d == null) return '';
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }
}