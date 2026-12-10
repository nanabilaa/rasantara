import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/cache_service.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_network_image.dart';
import '../widgets/food_log_card.dart';
import '../widgets/offline_banner.dart';
import 'detail_food_log_screen.dart';
import 'profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.initialHashtag});

  final String? initialHashtag;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  List<dynamic> _results = [];
  List<String> _hashtags = const [
    'StreetFood',
    'KulinerIndonesia',
    'DessertLovers',
  ];
  String? _selectedHashtag;
  bool _isLoading = false;
  bool _isOffline = false;
  bool _isUserSearch = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedHashtag = widget.initialHashtag;
    _loadHashtags();
    if (_selectedHashtag != null && _selectedHashtag!.isNotEmpty) {
      _loadByHashtag(_selectedHashtag!);
    } else {
      _loadExplore();
    }
  }

  Future<void> _loadHashtags() async {
    try {
      final res = await context.read<ApiClient>().getHashtags();
      if (res is Map<String, dynamic>) {
        await CacheService.saveJson(CacheService.hashtagsKey, res);
      }
      final list = (res['data'] as List?) ?? [];
      final tags = list
          .map((e) => (e as Map<String, dynamic>)['display_name']?.toString() ?? '')
          .where((t) => t.isNotEmpty)
          .toList();
      if (tags.isNotEmpty && mounted) {
        setState(() => _hashtags = tags);
      }
    } catch (_) {
      final cached = await CacheService.loadJson(CacheService.hashtagsKey);
      if (cached != null && cached['data'] is List && mounted) {
        final tags = (cached['data'] as List)
            .map((e) => (e as Map<String, dynamic>)['display_name']?.toString() ?? '')
            .where((t) => t.isNotEmpty)
            .toList();
        if (tags.isNotEmpty) {
          setState(() => _hashtags = tags);
        }
      }
    }
  }

  Future<void> _loadByHashtag(String tag) async {
    setState(() {
      _selectedHashtag = tag;
      _isUserSearch = false;
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await context.read<ApiClient>().getFoodLogsByHashtag(tag);
      if (!mounted) return;
      if (res is Map<String, dynamic>) {
        await CacheService.saveJson(CacheService.hashtagPostsKey(tag), res);
      }
      setState(() {
        _results = res['data'] ?? [];
        _isOffline = false;
        _isLoading = false;
      });
    } catch (e) {
      if (e is ApiException && e.statusCode == 0) {
        final cached =
            await CacheService.loadJson(CacheService.hashtagPostsKey(tag));
        if (!mounted) return;
        if (cached != null && cached['data'] is List) {
          setState(() {
            _results = cached['data'] as List;
            _isOffline = true;
            _error = null;
            _isLoading = false;
          });
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExplore() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await context.read<ApiClient>().getExplore();
      if (!mounted) return;
      if (res is Map<String, dynamic>) {
        await CacheService.saveJson(CacheService.exploreKey, res);
      }
      setState(() {
        _results = res['data'] ?? [];
        _isUserSearch = false;
        _isOffline = false;
        _isLoading = false;
      });
    } catch (e) {
      if (e is ApiException && e.statusCode == 0) {
        final cached = await CacheService.loadJson(CacheService.exploreKey);
        if (!mounted) return;
        if (cached != null && cached['data'] is List) {
          setState(() {
            _results = cached['data'] as List;
            _isUserSearch = false;
            _isOffline = true;
            _error = null;
            _isLoading = false;
          });
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _search(String query, {bool? userMode}) async {
    final trimmed = query.trim();
    final searchUsers = userMode ?? _isUserSearch;

    if (trimmed.isEmpty) {
      if (searchUsers) {
        setState(() {
          _results = [];
          _isUserSearch = true;
          _error = null;
        });
        return;
      }
      return _loadExplore();
    }

    setState(() {
      _isLoading = true;
      _isUserSearch = searchUsers;
      _error = null;
    });

    try {
      final api = context.read<ApiClient>();
      final res = searchUsers
          ? await api.searchUsers(trimmed)
          : await api.searchFoodLogs(trimmed);
      final rawData = res['data'];
      final List<dynamic> list = rawData is List
          ? rawData
          : (rawData is Map && rawData['data'] is List
              ? rawData['data'] as List
              : []);
      if (!mounted) return;
      setState(() {
        _results = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Jelajah Rasa',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (q) => _search(q),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: _isUserSearch
                        ? 'Cari nama atau username pengguna...'
                        : 'Cari makanan atau tempat makan...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              _search('', userMode: false);
                            },
                          )
                        : null,
                    fillColor: AppColors.surface,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _FilterChip(
                      label: 'Makanan',
                      icon: Icons.fastfood_rounded,
                      selected: !_isUserSearch,
                      onTap: () {
                        setState(() => _selectedHashtag = null);
                        _search(_searchCtrl.text, userMode: false);
                      },
                    ),
                    const SizedBox(width: 10),
                    _FilterChip(
                      label: 'Pengguna',
                      icon: Icons.people_alt_rounded,
                      selected: _isUserSearch,
                      onTap: () {
                        setState(() => _selectedHashtag = null);
                        _search(_searchCtrl.text, userMode: true);
                      },
                    ),
                  ],
                ),
                if (!_isUserSearch) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _hashtags.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, index) {
                        if (index == 0) {
                          final selected = _selectedHashtag == null;
                          return ChoiceChip(
                            label: const Text('Semua'),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : AppColors.text,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            onSelected: (_) {
                              setState(() => _selectedHashtag = null);
                              _loadExplore();
                            },
                          );
                        }
                        final tag = _hashtags[index - 1];
                        final selected =
                            _selectedHashtag?.toLowerCase() == tag.toLowerCase();
                        return ChoiceChip(
                          label: Text('#$tag'),
                          selected: selected,
                          selectedColor: AppColors.accent,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppColors.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          side: BorderSide(
                            color: selected
                                ? AppColors.accent
                                : AppColors.accent.withValues(alpha: 0.35),
                          ),
                          onSelected: (_) => _loadByHashtag(tag),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_isOffline) const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () {
                if (_selectedHashtag != null && !_isUserSearch) {
                  return _loadByHashtag(_selectedHashtag!);
                }
                return _search(_searchCtrl.text);
              },
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          _EmptyState(
            icon: Icons.wifi_off_rounded,
            title: 'Gagal memuat data',
            subtitle: _error!,
            actionLabel: 'Coba Lagi',
            onAction: () => _search(_searchCtrl.text),
          ),
        ],
      );
    }

    if (_results.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          _EmptyState(
            icon: _isUserSearch
                ? Icons.person_search_rounded
                : Icons.travel_explore_rounded,
            title: _isUserSearch
                ? 'Cari pengguna Rasantara'
                : 'Belum ada hasil ditemukan',
            subtitle: _isUserSearch
                ? 'Ketik nama atau username di kolom pencarian di atas.'
                : 'Coba kata kunci lain atau tarik ke bawah untuk memuat ulang.',
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _results.length,
      itemBuilder: (ctx, i) {
        if (_isUserSearch) {
          final user = _results[i] as Map<String, dynamic>;
          final userId = (user['id'] as num?)?.toInt();
          final currentUserId = ctx.read<AuthProvider>().user?.id;
          final isSelf = userId != null && currentUserId == userId;
          final userName = user['name']?.toString() ?? '';
          final username = user['username']?.toString() ?? '';
          final avatarUrl = user['avatar_url']?.toString() ?? '';
          final isFollowing = user['is_following'] == true;
          final token = ctx.read<ApiClient>().token;
          final initial =
              userName.isNotEmpty ? userName[0].toUpperCase() : '?';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.accent, AppColors.gold],
                  ),
                ),
                child: ClipOval(
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: avatarUrl.isNotEmpty
                        ? AuthNetworkImage(
                            url: avatarUrl,
                            token: token,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          )
                        : CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.field,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              title: Text(
                userName.isNotEmpty ? userName : 'Pengguna',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              subtitle: username.isNotEmpty
                  ? Text(
                      '@$username',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    )
                  : null,
              trailing: (!isSelf && userId != null)
                  ? SizedBox(
                      height: 34,
                      child: OutlinedButton(
                        onPressed: () async {
                          final api = ctx.read<ApiClient>();
                          final messenger = ScaffoldMessenger.of(ctx);
                          try {
                            if (isFollowing) {
                              await api.unfollowUser(userId);
                              if (mounted) {
                                setState(() => user['is_following'] = false);
                              }
                            } else {
                              await api.followUser(userId);
                              if (mounted) {
                                setState(() => user['is_following'] = true);
                              }
                            }
                          } catch (e) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          backgroundColor: isFollowing
                              ? Colors.transparent
                              : AppColors.accent,
                          foregroundColor:
                              isFollowing ? AppColors.muted : Colors.white,
                          side: BorderSide(
                            color: isFollowing
                                ? AppColors.border
                                : AppColors.accent,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Text(
                          isFollowing ? 'Mengikuti' : 'Ikuti',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: AppColors.muted,
                    ),
              onTap: userId == null
                  ? null
                  : () async {
                      await Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(userId: userId),
                        ),
                      );
                      if (mounted && _searchCtrl.text.trim().length >= 2) {
                        _search(_searchCtrl.text, userMode: true);
                      }
                    },
            ),
          );
        }

        final log = FoodLog.fromJson(_results[i]);
        return FoodLogCard(
          log: log,
          onTap: () => Navigator.push(
            ctx,
            MaterialPageRoute(
              builder: (_) => DetailFoodLogScreen(foodLogId: log.id),
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppColors.muted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 64, color: AppColors.muted.withValues(alpha: 0.45)),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.muted,
            height: 1.4,
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
        ],
      ],
    );
  }
}
