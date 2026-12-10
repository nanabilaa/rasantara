class FoodLog {
  final int id;
  final int userId;
  final String foodName;
  final String? placeName;
  final String? eatenAt;
  final double rating;
  final String? review;
  final String? photoPath;
  final String visibility;
  final String authorName;
  final String authorUsername;
  final String? authorAvatarUrl;
  final int likesCount;
  final bool isLiked;
  final bool isBookmarked;
  final List<String> hashtags;

  FoodLog({
    required this.id,
    required this.userId,
    required this.foodName,
    this.placeName,
    this.eatenAt,
    required this.rating,
    this.review,
    this.photoPath,
    required this.visibility,
    required this.authorName,
    required this.authorUsername,
    this.authorAvatarUrl,
    this.likesCount = 0,
    this.isLiked = false,
    this.isBookmarked = false,
    this.hashtags = const [],
  });

  factory FoodLog.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final photoUrlFromApi = json['photo_url']?.toString();
    final photoPathFromApi = json['photo_path']?.toString();
    return FoodLog(
      id: json['id'] as int,
      userId: (json['user_id'] as num?)?.toInt() ??
          (user?['id'] as num?)?.toInt() ??
          0,
      foodName: json['food_name']?.toString() ?? '',
      placeName: json['place_name']?.toString(),
      eatenAt: json['eaten_at']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      review: json['review']?.toString(),
      photoPath: (photoUrlFromApi != null && photoUrlFromApi.isNotEmpty)
          ? photoUrlFromApi
          : photoPathFromApi,
      visibility: json['visibility']?.toString() ?? 'public',
      authorName: user?['name']?.toString() ?? 'Pengguna',
      authorUsername: user?['username']?.toString() ?? '',
      authorAvatarUrl: user?['avatar_url']?.toString(),
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] == true,
      isBookmarked: json['is_bookmarked'] == true,
      hashtags: (json['hashtags'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
    );
  }

  String? get photoUrl {
    final path = photoPath?.trim();
    if (path == null || path.isEmpty) {
      return null;
    }

    if (path.startsWith('http')) {
      return path;
    }

    return null;
  }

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
