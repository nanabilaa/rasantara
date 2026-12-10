class AppUser {
  final int id;
  final String name;
  final String username;
  final String email;
  final String? bio;
  final String? avatarUrl;
  final int foodLogsCount;
  final int followersCount;
  final int followingCount;
  final bool isFollowing;

  AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    this.bio,
    this.avatarUrl,
    this.foodLogsCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.isFollowing = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: (json['id'] as num).toInt(),
        name: json['name']?.toString() ?? '',
        username: json['username']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        bio: json['bio']?.toString(),
        avatarUrl: json['avatar_url']?.toString(),
        foodLogsCount: (json['food_logs_count'] as num?)?.toInt() ?? 0,
        followersCount: (json['followers_count'] as num?)?.toInt() ?? 0,
        followingCount: (json['following_count'] as num?)?.toInt() ?? 0,
        isFollowing: json['is_following'] == true,
      );
}
