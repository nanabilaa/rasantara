import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../widgets/food_log_card.dart';
import 'detail_food_log_screen.dart';
import 'profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  List<dynamic> _results = [];
  bool _isLoading = false;
  bool _isUserSearch = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExplore();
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
      setState(() {
        _results = res['data'] ?? [];
        _isUserSearch = false;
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
      if (!mounted) return;
      setState(() {
        _results = res['data'] ?? [];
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
                      onTap: () => _search(_searchCtrl.text, userMode: false),
                    ),
                    const SizedBox(width: 10),
                    _FilterChip(
                      label: 'Pengguna',
                      icon: Icons.people_alt_rounded,
                      selected: _isUserSearch,
                      onTap: () => _search(_searchCtrl.text, userMode: true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _search(_searchCtrl.text),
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
          final user = _results[i];
          final userName = user['name']?.toString() ?? '';
          final username = user['username']?.toString() ?? '';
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
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 18,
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
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.muted,
              ),
              onTap: () => Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(userId: user['id']),
                ),
              ),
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
