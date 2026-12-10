import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_network_image.dart';
import '../widgets/food_log_card.dart';
import 'bookmarks_screen.dart';
import 'catat_rasa_screen.dart';
import 'detail_food_log_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final int? userId; // Null berarti profil sendiri
  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  List<FoodLog> _posts = [];
  bool _isLoading = true;
  bool _isFollowing = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final api = context.read<ApiClient>();
      final res = widget.userId == null
          ? await api.getMyProfile()
          : await api.getUserProfile(widget.userId!);

      final userData =
          (res['user'] ?? res['data'] ?? res) as Map<String, dynamic>;
      final profileUserId = (userData['id'] as num?)?.toInt();

      List<FoodLog> loadedPosts = [];
      if (profileUserId != null) {
        final postsRes = await api.getUserFoodLogs(profileUserId);
        final list = (postsRes['data'] as List?) ?? [];
        loadedPosts = list
            .map((e) => FoodLog.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      if (!mounted) return;
      setState(() {
        _user = userData;
        _isFollowing = userData['is_following'] == true;
        _posts = loadedPosts;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openEditProfile() async {
    if (_user == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          initialName: _user!['name']?.toString() ?? '',
          initialUsername: _user!['username']?.toString() ?? '',
          initialBio: _user!['bio']?.toString(),
          initialAvatarUrl: _user!['avatar_url']?.toString(),
        ),
      ),
    );
    if (updated == true && mounted) {
      _loadProfile();
    }
  }

  Future<void> _openFollowList({required bool followers}) async {
    final profileUserId = (_user?['id'] as num?)?.toInt();
    if (profileUserId == null) return;

    final api = context.read<ApiClient>();
    final token = api.token;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollCtrl) {
            return FutureBuilder<dynamic>(
              future: followers
                  ? api.getUserFollowers(profileUserId)
                  : api.getUserFollowing(profileUserId),
              builder: (_, snapshot) {
                return Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        followers ? 'Pengikut' : 'Mengikuti',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snapshot.hasError) {
                            return const Center(
                              child: Text('Gagal memuat daftar pengguna.'),
                            );
                          }
                          final list =
                              (snapshot.data?['data'] as List?) ?? [];
                          if (list.isEmpty) {
                            return Center(
                              child: Text(
                                followers
                                    ? 'Belum ada pengikut.'
                                    : 'Belum mengikuti siapa pun.',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            );
                          }
                          return ListView.separated(
                            controller: scrollCtrl,
                            itemCount: list.length,
                            separatorBuilder: (context, index) => const Divider(
                              height: 1,
                              color: AppColors.border,
                            ),
                            itemBuilder: (_, index) {
                              final u = list[index] as Map<String, dynamic>;
                              final uName = u['name']?.toString() ?? 'Pengguna';
                              final uUsername = u['username']?.toString() ?? '';
                              final uAvatar = u['avatar_url']?.toString();
                              final uInitial = uName.isNotEmpty
                                  ? uName[0].toUpperCase()
                                  : '?';
                              final targetId = (u['id'] as num?)?.toInt();

                              return ListTile(
                                leading: ClipOval(
                                  child: SizedBox(
                                    width: 42,
                                    height: 42,
                                    child: (uAvatar != null &&
                                            uAvatar.isNotEmpty)
                                        ? AuthNetworkImage(
                                            url: uAvatar,
                                            token: token,
                                            width: 42,
                                            height: 42,
                                            fit: BoxFit.cover,
                                          )
                                        : CircleAvatar(
                                            backgroundColor: AppColors.primary,
                                            child: Text(
                                              uInitial,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                                title: Text(
                                  uName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.text,
                                  ),
                                ),
                                subtitle: Text(
                                  '@$uUsername',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                                onTap: targetId == null
                                    ? null
                                    : () {
                                        Navigator.pop(sheetCtx);
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ProfileScreen(userId: targetId),
                                          ),
                                        );
                                      },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _deletePost(FoodLog log) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan'),
        content: Text('Yakin ingin menghapus "${log.foodName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<ApiClient>().deleteFoodLog(log.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil dihapus')),
      );
      _loadProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Gagal memuat profil'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadProfile,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final token = context.read<ApiClient>().token;
    final currentUserId = context.read<AuthProvider>().user?.id;
    final profileUserId = (_user!['id'] as num?)?.toInt();
    final isOwnProfile =
        widget.userId == null ||
        (currentUserId != null && profileUserId == currentUserId);

    final name = _user!['name']?.toString() ?? '';
    final username = _user!['username']?.toString() ?? '';
    final email = _user!['email']?.toString() ?? '';
    final bio = _user!['bio']?.toString().trim() ?? '';
    final avatarUrl = _user!['avatar_url']?.toString() ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final postsCount =
        '${_user!['food_logs_count'] ?? _user!['posts_count'] ?? _posts.length}';
    final followersCount = '${_user!['followers_count'] ?? 0}';
    final followingCount = '${_user!['following_count'] ?? 0}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isOwnProfile ? 'Profil Saya' : 'Profil Pengguna',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (isOwnProfile)
            IconButton(
              tooltip: 'Keluar dari Akun',
              onPressed: () => context.read<AuthProvider>().logout(),
              icon: Icon(Icons.logout_rounded, color: Colors.red.shade600),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 100,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.accent],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -44,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: SizedBox(
                              width: 88,
                              height: 88,
                              child: avatarUrl.isNotEmpty
                                  ? AuthNetworkImage(
                                      url: avatarUrl,
                                      token: token,
                                      width: 88,
                                      height: 88,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: AppColors.primary,
                                      alignment: Alignment.center,
                                      child: Text(
                                        initial,
                                        style: const TextStyle(
                                          fontSize: 34,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 54),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Text(
                          name.isNotEmpty ? name : 'Pengguna',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        if (username.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '@$username',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                        if (isOwnProfile && email.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        if (bio.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            bio,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 13.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: AppColors.border),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        Expanded(child: _stat('Postingan', postsCount)),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _openFollowList(followers: true),
                            child: _stat('Pengikut', followersCount),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _openFollowList(followers: false),
                            child: _stat('Mengikuti', followingCount),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!isOwnProfile)
              ElevatedButton.icon(
                onPressed: () async {
                  final api = context.read<ApiClient>();
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    if (_isFollowing) {
                      await api.unfollowUser(widget.userId!);
                      if (mounted) {
                        setState(() {
                          _isFollowing = false;
                          final c =
                              (_user!['followers_count'] as num?)?.toInt() ?? 1;
                          _user!['followers_count'] = (c - 1).clamp(0, 999999);
                        });
                      }
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Berhenti mengikuti')),
                      );
                    } else {
                      await api.followUser(widget.userId!);
                      if (mounted) {
                        setState(() {
                          _isFollowing = true;
                          final c =
                              (_user!['followers_count'] as num?)?.toInt() ?? 0;
                          _user!['followers_count'] = c + 1;
                        });
                      }
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Berhasil mengikuti')),
                      );
                    }
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                },
                icon: Icon(
                  _isFollowing ? Icons.check_rounded : Icons.person_add_rounded,
                ),
                label: Text(_isFollowing ? 'Mengikuti' : 'Ikuti'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isFollowing ? AppColors.muted : AppColors.accent,
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _openEditProfile,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Profil'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BookmarksScreen(),
                          ),
                        );
                        if (mounted) _loadProfile();
                      },
                      icon: const Icon(Icons.bookmark_outline_rounded),
                      label: const Text('Tersimpan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text(
                  'Postingan Kuliner',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_posts.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_posts.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.restaurant_menu_rounded,
                      size: 36,
                      color: AppColors.muted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isOwnProfile
                          ? 'Belum ada postingan kuliner.'
                          : 'Pengguna ini belum memiliki postingan publik.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              )
            else
              ..._posts.map(
                (log) => FoodLogCard(
                  log: log,
                  onTap: () async {
                    final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => DetailFoodLogScreen(foodLogId: log.id),
                      ),
                    );
                    if (changed == true && mounted) {
                      _loadProfile();
                    }
                  },
                  onEdit: isOwnProfile
                      ? () async {
                          final updated =
                              await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => CatatRasaScreen(
                                existingLog: log,
                              ),
                            ),
                          );
                          if (updated == true && mounted) {
                            _loadProfile();
                          }
                        }
                      : null,
                  onDelete: isOwnProfile ? () => _deletePost(log) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
