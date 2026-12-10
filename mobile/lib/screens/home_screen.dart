
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/feed_provider.dart';
import '../widgets/auth_network_image.dart';
import '../widgets/food_log_card.dart';
import '../widgets/offline_banner.dart';
import 'bookmarks_screen.dart';
import 'catat_rasa_screen.dart';
import 'detail_food_log_screen.dart';
import 'explore_screen.dart';
import 'journal_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => FeedProvider(ctx.read<ApiClient>())..refresh(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  final _scroll = ScrollController();
  int _selectedIndex = 0;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();

    _scroll.addListener(() {
      if (_scroll.position.pixels >=
          _scroll.position.maxScrollExtent - 300) {
        context.read<FeedProvider>().loadMore();
      }
    });

    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    try {
      final res = await context.read<ApiClient>().getUnreadNotifCount();

      if (!mounted) return;

      final count =
          res['unread_count'] ?? res['count'] ?? res['data'] ?? 0;

      setState(() {
        _unreadCount =
            count is int ? count : int.tryParse('$count') ?? 0;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openCatatRasa() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CatatRasaScreen(),
      ),
    );

    if (!mounted) return;

    context.read<FeedProvider>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex == 2 ? 0 : _selectedIndex,
        children: [
          _buildFeedTab(),
          const ExploreScreen(),
          const SizedBox.shrink(),
          const JournalScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) {
          if (i == 2) {
            _openCatatRasa();
            return;
          }

          setState(() => _selectedIndex = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Catat Rasa',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Jurnal',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildFeedTab() {
    final feed = context.watch<FeedProvider>();
    final currentUser = context.watch<AuthProvider>().user;
    final currentUserId = currentUser?.id;
    final name = currentUser?.name ?? '';

    final firstName = name.trim().isNotEmpty
        ? name.trim().split(' ').first
        : 'Foodie';

    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Rasantara',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 20,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Koleksi Tersimpan',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BookmarksScreen(),
                ),
              );
              if (mounted) {
                context.read<FeedProvider>().refresh();
              }
            },
            icon: const Icon(
              Icons.bookmark_outline_rounded,
              size: 25,
            ),
          ),
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationScreen(),
                ),
              );

              if (!mounted) return;

              _loadUnreadCount();
            },
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  size: 25,
                ),
                if (_unreadCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _unreadCount > 9 ? '9+' : '$_unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'profile') {
                setState(() => _selectedIndex = 4);
              } else if (v == 'logout') {
                context.read<AuthProvider>().logout();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'profile',
                child: Text('Profil Saya'),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Keluar'),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.only(
                right: 16,
                left: 4,
              ),
              child: ClipOval(
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: (currentUser?.avatarUrl != null &&
                          currentUser!.avatarUrl!.isNotEmpty)
                      ? AuthNetworkImage(
                          url: currentUser.avatarUrl!,
                          token: context.read<ApiClient>().token,
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                        )
                      : CircleAvatar(
                          radius: 17,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (feed.isOffline) const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await feed.refresh();
                await _loadUnreadCount();
              },
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
            _HeroGreetingCard(
              firstName: firstName,
              onCreateTap: _openCatatRasa,
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cerita Makan Terbaru',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                    letterSpacing: -0.2,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _selectedIndex = 1);
                  },
                  icon: const Icon(
                    Icons.explore_outlined,
                    size: 16,
                  ),
                  label: const Text('Jelajah'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (feed.items.isEmpty && feed.isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (feed.items.isEmpty && feed.error != null)
              _InfoState(
                icon: Icons.wifi_off_rounded,
                message: feed.error!,
                actionLabel: 'Coba Lagi',
                onAction: feed.refresh,
              )
            else if (feed.items.isEmpty)
              _InfoState(
                icon: Icons.ramen_dining_rounded,
                message:
                    'Belum ada cerita makan.\nIkuti teman atau buat catatan pertamamu!',
                actionLabel: 'Catat Rasa Sekarang',
                onAction: _openCatatRasa,
              )
            else
              ...feed.items.map(
                (log) => FoodLogCard(
                  log: log,
                  onTap: () async {
                    final changed =
                        await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => DetailFoodLogScreen(
                          foodLogId: log.id,
                        ),
                      ),
                    );

                    if (changed == true && mounted) {
                      feed.refresh();
                    }
                  },
                  onEdit:
                      currentUserId != null &&
                              log.userId == currentUserId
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
                                feed.refresh();
                              }
                            }
                          : null,
                  onDelete:
                      currentUserId != null &&
                              log.userId == currentUserId
                          ? () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (dCtx) => AlertDialog(
                                  title: const Text('Hapus Catatan?'),
                                  content: Text(
                                    'Catatan "${log.foodName}" akan dihapus permanen.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(dCtx, false);
                                      },
                                      child: const Text('Batal'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(dCtx, true);
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.redAccent,
                                      ),
                                      child: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              );

                              if (ok != true || !mounted) return;

                              try {
                                await context
                                    .read<ApiClient>()
                                    .deleteFoodLog(log.id);

                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Catatan berhasil dihapus',
                                    ),
                                  ),
                                );

                                feed.refresh();
                              } catch (e) {
                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Gagal menghapus: $e'),
                                  ),
                                );
                              }
                            }
                          : null,
                ),
              ),

            if (feed.items.isNotEmpty && feed.isLoading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),

                if (feed.items.isNotEmpty && feed.error != null)
                  _InfoState(
                    icon: Icons.error_outline_rounded,
                    message: feed.error!,
                    actionLabel: 'Muat Lagi',
                    onAction: feed.loadMore,
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  }
}

class _HeroGreetingCard extends StatelessWidget {
  const _HeroGreetingCard({
    required this.firstName,
    required this.onCreateTap,
  });

  final String firstName;
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primaryDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Halo, $firstName!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Lagi makan apa\nhari ini?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: onCreateTap,
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 18,
                  ),
                  label: const Text('Catat Rasa'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_dining_rounded,
              color: AppColors.gold,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoState extends StatelessWidget {
  const _InfoState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 32,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 54,
            color: AppColors.muted.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(
                  color: AppColors.primary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
