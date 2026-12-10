import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../widgets/food_log_card.dart';
import 'detail_food_log_screen.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<FoodLog> _items = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await context.read<ApiClient>().getBookmarks();
      final list = (res['data'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _items = list
            .map((e) => FoodLog.fromJson(e as Map<String, dynamic>))
            .toList();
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
          'Koleksi Tersimpan',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: _loadBookmarks,
        child: _buildBody(),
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
          Column(
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.muted),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _loadBookmarks,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 80),
          Column(
            children: [
              Icon(
                Icons.bookmark_border_rounded,
                size: 56,
                color: AppColors.muted,
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada postingan tersimpan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Ketuk ikon bookmark pada postingan kuliner favoritmu untuk menyimpannya di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 13.5),
              ),
            ],
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _items.length,
      itemBuilder: (ctx, i) {
        final log = _items[i];
        return FoodLogCard(
          log: log,
          onBookmarkChanged: (bookmarked) {
            if (!bookmarked && mounted) {
              setState(() {
                _items.removeWhere((item) => item.id == log.id);
              });
            }
          },
          onTap: () async {
            await Navigator.push(
              ctx,
              MaterialPageRoute(
                builder: (_) => DetailFoodLogScreen(foodLogId: log.id),
              ),
            );
            if (mounted) _loadBookmarks();
          },
        );
      },
    );
  }
}
