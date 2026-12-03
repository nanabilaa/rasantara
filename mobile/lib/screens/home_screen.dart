import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/feed_provider.dart';
import '../widgets/food_log_card.dart';
import 'catat_rasa_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // FeedProvider dibuat di sini supaya otomatis dibuang saat logout.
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

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        context.read<FeedProvider>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<FeedProvider>();
    final name = context.watch<AuthProvider>().user?.name ?? '';
    final firstName = name.split(' ').first;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rasantara',
            style: TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.w700)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'logout') context.read<AuthProvider>().logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'logout', child: Text('Keluar')),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary,
                child: Text(initial,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: feed.refresh,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Halo, $firstName!',
                style: const TextStyle(color: AppColors.muted)),
            const Text('Lagi makan apa hari ini?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            const Text('Cerita Makan Terbaru',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            if (feed.items.isEmpty && feed.isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (feed.items.isEmpty && feed.error != null)
              _InfoState(
                message: feed.error!,
                actionLabel: 'Coba lagi',
                onAction: feed.refresh,
              )
            else if (feed.items.isEmpty)
              const _InfoState(
                message:
                    'Belum ada cerita. Ikuti pengguna lain atau buat catatan pertamamu!',
              )
            else
              ...feed.items.map((log) => FoodLogCard(log: log)),
            if (feed.items.isNotEmpty && feed.isLoading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (feed.items.isNotEmpty && feed.error != null)
              _InfoState(
                message: feed.error!,
                actionLabel: 'Muat lagi',
                onAction: feed.loadMore,
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          if (i == 2) {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CatatRasaScreen()),
            );
          } else if (i != 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Halaman ini belum dibuat.')),
            );
          }
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Jelajah'),
          NavigationDestination(
              icon: Icon(Icons.add_circle_outline), label: 'Catat Rasa'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined), label: 'Jurnal'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}

class _InfoState extends StatelessWidget {
  const _InfoState({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted)),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}