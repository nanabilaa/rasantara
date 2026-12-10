import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/cache_service.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../widgets/food_log_card.dart';
import '../widgets/offline_banner.dart';
import 'catat_rasa_screen.dart';
import 'detail_food_log_screen.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  List<dynamic> _logs = [];
  bool _isLoading = true;
  bool _isOffline = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchLogs();
  }

  Future<void> _fetchLogs() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await context.read<ApiClient>().getFoodLogs();
      if (!mounted) return;
      if (res is Map<String, dynamic>) {
        await CacheService.saveJson(CacheService.myFoodLogsKey, res);
      }
      setState(() {
        _logs = res['data'] ?? [];
        _isOffline = false;
        _isLoading = false;
      });
    } catch (e) {
      if (e is ApiException && e.statusCode == 0) {
        final cached = await CacheService.loadJson(CacheService.myFoodLogsKey);
        if (!mounted) return;
        if (cached != null && cached['data'] is List) {
          setState(() {
            _logs = cached['data'] as List;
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jurnal Kulinerku'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CatatRasaScreen()),
          );
          _fetchLogs();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Catat Rasa',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          if (_isOffline) const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: _fetchLogs,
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
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 60),
          _InfoState(
            icon: Icons.wifi_off_rounded,
            message: 'Gagal memuat jurnal.\nPeriksa koneksi internetmu.',
            actionLabel: 'Coba Lagi',
            onAction: _fetchLogs,
          ),
        ],
      );
    }

    if (_logs.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: const [
          SizedBox(height: 60),
          _InfoState(
            icon: Icons.menu_book_rounded,
            message:
                'Jurnalmu masih kosong.\nYuk, mulai catat pengalaman rasa pertamamu!',
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _logs.length + 1,
      itemBuilder: (ctx, i) {
        if (i == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Koleksi Rasa Pribadimu',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_logs.length} pengalaman kuliner tercatat',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final log = FoodLog.fromJson(_logs[i - 1]);
        return FoodLogCard(
          log: log,
          onTap: () async {
            final changed = await Navigator.push<bool>(
              ctx,
              MaterialPageRoute(
                builder: (_) => DetailFoodLogScreen(foodLogId: log.id),
              ),
            );
            if (changed == true && mounted) {
              _fetchLogs();
            }
          },
          onEdit: () async {
            final updated = await Navigator.push<bool>(
              ctx,
              MaterialPageRoute(
                builder: (_) => CatatRasaScreen(existingLog: log),
              ),
            );
            if (updated == true && mounted) {
              _fetchLogs();
            }
          },
          onDelete: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (dCtx) => AlertDialog(
                title: const Text('Hapus Catatan?'),
                content: Text(
                  'Catatan "${log.foodName}" akan dihapus permanen.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dCtx, false),
                    child: const Text('Batal'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dCtx, true),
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
              await context.read<ApiClient>().deleteFoodLog(log.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Catatan berhasil dihapus')),
              );
              _fetchLogs();
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Gagal menghapus: $e')),
              );
            }
          },
        );
      },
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
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.field,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 42, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(140, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
