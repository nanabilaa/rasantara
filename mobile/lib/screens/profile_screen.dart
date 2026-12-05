import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_network_image.dart';
import '../widgets/food_log_card.dart';
import 'catat_rasa_screen.dart';
import 'detail_food_log_screen.dart';
import 'notification_screen.dart';

class ProfileScreen extends StatefulWidget {
  final int? userId; // Null berarti profil sendiri
  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _user;
  List<FoodLog> _logs = [];
  List<dynamic> _followers = [];
  List<dynamic> _following = [];
  bool _isLoading = true;
  bool _isFollowing = false;
  late TabController _tabController;

  bool get _isOwnProfile => widget.userId == null;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final api = context.read<ApiClient>();
      final myId = context.read<AuthProvider>().user?.id;

      Map<String, dynamic>? userMap;
      if (_isOwnProfile) {
        final res = await api.getMyProfile();
        userMap = (res['user'] ?? res['data'] ?? res) as Map<String, dynamic>;
      } else {
        // Ambil info dari followers/explore jika melihat profil user lain
        userMap = {
          'id': widget.userId,
          'name': 'Penjelajah Kuliner',
          'username': 'user_${widget.userId}',
        };
      }

      final targetId = (userMap['id'] as num?)?.toInt() ?? widget.userId ?? myId;

      List<FoodLog> logs = [];
      if (_isOwnProfile) {
        final logsRes = await api.getFoodLogs();
        final rawLogs = (logsRes['data'] as List?) ?? [];
        logs = rawLogs
            .map((e) => FoodLog.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        final exploreRes = await api.getExplore();
        final rawLogs = (exploreRes['data'] as List?) ?? [];
        logs = rawLogs
            .map((e) => FoodLog.fromJson(e as Map<String, dynamic>))
            .where((l) => l.userId == targetId)
            .toList();
        if (logs.isNotEmpty) {
          userMap = {
            'id': targetId,
            'name': logs.first.authorName,
            'username': logs.first.authorUsername,
          };
        }
      }

      List<dynamic> followers = [];
      List<dynamic> following = [];
      bool isFollowing = false;

      if (targetId != null) {
        try {
          final fRes = await api.getUserFollowers(targetId);
          followers = (fRes['data'] as List?) ?? [];
          if (!_isOwnProfile && myId != null) {
            isFollowing = followers.any((u) => u['id'] == myId);
          }
        } catch (_) {}

        try {
          final fgRes = await api.getUserFollowing(targetId);
          following = (fgRes['data'] as List?) ?? [];
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _user = userMap;
        _logs = logs;
        _followers = followers;
        _following = following;
        _isFollowing = isFollowing;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat profil: $e')),
      );
    }
  }

  Future<void> _toggleFollow() async {
    if (_isOwnProfile) return;
    final next = !_isFollowing;
    setState(() => _isFollowing = next);

    try {
      final api = context.read<ApiClient>();
      if (next) {
        await api.followUser(widget.userId!);
      } else {
        await api.unfollowUser(widget.userId!);
      }
      _loadProfile();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFollowing = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _showFollowList(String title, List<dynamic> users) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                '$title (${users.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Divider(height: 1),
            if (users.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Belum ada data',
                  style: TextStyle(color: AppColors.muted),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: users.length,
                  itemBuilder: (ctx, i) {
                    final u = users[i];
                    final uName = u['name']?.toString() ?? 'Pengguna';
                    final uUsername = u['username']?.toString() ?? '';
                    final init =
                        uName.isNotEmpty ? uName[0].toUpperCase() : '?';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.field,
                        child: Text(
                          init,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        uName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: uUsername.isNotEmpty
                          ? Text(
                              '@$uUsername',
                              style: const TextStyle(color: AppColors.muted),
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfileScreen(userId: u['id']),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showSettingsSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Pengaturan Akun',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.add_circle_outline_rounded,
                  color: AppColors.primary),
              title: const Text('Catat Pengalaman Rasa'),
              onTap: () async {
                Navigator.pop(sheetCtx);
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const CatatRasaScreen()),
                );
                if (created == true && mounted) _loadProfile();
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined,
                  color: AppColors.primary),
              title: const Text('Notifikasi'),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.logout_rounded, color: Colors.redAccent),
              title: const Text(
                'Keluar Akun',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                context.read<AuthProvider>().logout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteLog(FoodLog log) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: Text('Catatan "${log.foodName}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dCtx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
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
        SnackBar(content: Text('Gagal menghapus: $e')),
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
        body: const Center(child: Text('Gagal memuat profil')),
      );
    }

    final name = _user!['name']?.toString() ?? 'Pengguna';
    final username = _user!['username']?.toString() ?? 'username';
    final email = _user!['email']?.toString();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: _loadProfile,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                expandedHeight: 195.0,
                floating: false,
                pinned: true,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                actions: [
                  if (_isOwnProfile)
                    IconButton(
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: Colors.white,
                      ),
                      tooltip: 'Pengaturan',
                      onPressed: _showSettingsSheet,
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.primaryDark, AppColors.primary],
                          ),
                        ),
                      ),
                      Positioned(
                        top: -30,
                        right: -30,
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 20,
                        left: 20,
                        right: 20,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            CircleAvatar(
                              radius: 38,
                              backgroundColor: Colors.white,
                              child: CircleAvatar(
                                radius: 35,
                                backgroundColor: AppColors.field,
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '@$username',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  if (email != null && email.isNotEmpty)
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.white60,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: Column(
            children: [
              // Bagian Statistik & Tombol Aksi
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStat('Postingan', '${_logs.length}'),
                        _buildStat(
                          'Pengikut',
                          '${_followers.length}',
                          onTap: () => _showFollowList('Pengikut', _followers),
                        ),
                        _buildStat(
                          'Mengikuti',
                          '${_following.length}',
                          onTap: () =>
                              _showFollowList('Mengikuti', _following),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (!_isOwnProfile)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _toggleFollow,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isFollowing
                                ? AppColors.field
                                : AppColors.accent,
                            foregroundColor:
                                _isFollowing ? AppColors.text : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: _isFollowing
                                  ? const BorderSide(color: AppColors.border)
                                  : BorderSide.none,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(
                            _isFollowing ? 'Mengikuti' : 'Ikuti',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final created = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CatatRasaScreen(),
                              ),
                            );
                            if (created == true && mounted) _loadProfile();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            minimumSize: const Size.fromHeight(44),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Catat Pengalaman Rasa'),
                        ),
                      ),
                  ],
                ),
              ),

              // Tab Bar
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.border),
                    bottom: BorderSide(color: AppColors.border),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.muted,
                  indicatorColor: AppColors.accent,
                  tabs: const [
                    Tab(icon: Icon(Icons.grid_on_rounded, size: 20)),
                    Tab(icon: Icon(Icons.view_agenda_outlined, size: 20)),
                  ],
                ),
              ),

              // Tab Bar View
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPostGrid(),
                    _buildPostList(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPosts() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.field,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                size: 38,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada catatan kuliner',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostGrid() {
    if (_logs.isEmpty) return _buildEmptyPosts();
    final token = context.read<ApiClient>().token;

    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: _logs.length,
      itemBuilder: (context, index) {
        final log = _logs[index];
        final hasPhoto = log.photoUrl != null && log.photoUrl!.isNotEmpty;
        return GestureDetector(
          onTap: () async {
            final changed = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => DetailFoodLogScreen(foodLogId: log.id),
              ),
            );
            if (changed == true && mounted) _loadProfile();
          },
          child: hasPhoto
              ? AuthNetworkImage(
                  url: log.photoUrl!,
                  token: token,
                  height: double.infinity,
                  width: double.infinity,
                  fit: BoxFit.cover,
                )
              : Container(
                  color: AppColors.field,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.restaurant_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        log.foodName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildPostList() {
    if (_logs.isEmpty) return _buildEmptyPosts();
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _logs.length,
      itemBuilder: (ctx, i) {
        final log = _logs[i];
        return FoodLogCard(
          log: log,
          onTap: () async {
            final changed = await Navigator.push<bool>(
              ctx,
              MaterialPageRoute(
                builder: (_) => DetailFoodLogScreen(foodLogId: log.id),
              ),
            );
            if (changed == true && mounted) _loadProfile();
          },
          onEdit: _isOwnProfile
              ? () async {
                  final updated = await Navigator.push<bool>(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => CatatRasaScreen(existingLog: log),
                    ),
                  );
                  if (updated == true && mounted) _loadProfile();
                }
              : null,
          onDelete: _isOwnProfile ? () => _deleteLog(log) : null,
        );
      },
    );
  }
}
