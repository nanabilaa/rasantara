class AppUser {
  final int id;
  final String name;
  final String username;
  final String email;

  AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as int,
        name: json['name']?.toString() ?? '',
        username: json['username']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
      );
}