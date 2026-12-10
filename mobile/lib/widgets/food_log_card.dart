import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../screens/explore_screen.dart';
import '../screens/profile_screen.dart';
import 'auth_network_image.dart';

class FoodLogCard extends StatelessWidget {
  const FoodLogCard({
    super.key,
    required this.log,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onBookmarkChanged,
  });

  final FoodLog log;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final ValueChanged<bool>? onBookmarkChanged;

  @override
  Widget build(BuildContext context) {
    final token = context.read<ApiClient>().token;
    final initial =
        log.authorName.isNotEmpty ? log.authorName[0].toUpperCase() : '?';
    final hasPhoto = log.photoUrl != null && log.photoUrl!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HEADER: Avatar & Nama ---
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: log.userId > 0
                            ? () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ProfileScreen(userId: log.userId),
                                  ),
                                )
                            : null,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [AppColors.accent, AppColors.gold],
                                ),
                              ),
                              child: ClipOval(
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: (log.authorAvatarUrl != null &&
                                          log.authorAvatarUrl!.isNotEmpty)
                                      ? AuthNetworkImage(
                                          url: log.authorAvatarUrl!,
                                          token: token,
                                          width: 32,
                                          height: 32,
                                          fit: BoxFit.cover,
                                        )
                                      : CircleAvatar(
                                          radius: 16,
                                          backgroundColor: AppColors.field,
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '@${log.authorUsername} · ${log.eatenAtLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: log.visibility == 'public'
                            ? AppColors.field
                            : AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            log.visibility == 'public'
                                ? Icons.public
                                : Icons.lock_outline,
                            size: 12,
                            color: log.visibility == 'public'
                                ? AppColors.primary
                                : AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            log.visibility == 'public' ? 'Publik' : 'Privat',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: log.visibility == 'public'
                                  ? AppColors.primary
                                  : AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onEdit != null || onDelete != null) ...[
                      const SizedBox(width: 4),
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          size: 20,
                          color: AppColors.muted,
                        ),
                        padding: EdgeInsets.zero,
                        onSelected: (value) {
                          if (value == 'edit') onEdit?.call();
                          if (value == 'delete') onDelete?.call();
                        },
                        itemBuilder: (_) => [
                          if (onEdit != null)
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                          if (onDelete != null)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: Colors.redAccent,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Hapus',
                                    style: TextStyle(color: Colors.redAccent),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // --- FOTO MAKANAN ---
              if (hasPhoto) _buildImage(token),

              // --- KONTEN: Nama, Tempat, Rating, Ulasan ---
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.foodName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (log.placeName != null && log.placeName!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 15,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              log.placeName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    _Stars(rating: log.rating),
                    if (log.review != null && log.review!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        log.review!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: Color(0xFF3A4856),
                        ),
                      ),
                    ],
                    if (log.hashtags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: log.hashtags
                            .map(
                              (tag) => InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ExploreScreen(initialHashtag: tag),
                                  ),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentSoft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '#$tag',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _LikeAction(log: log),
                        _BookmarkAction(
                          log: log,
                          onChanged: onBookmarkChanged,
                        ),
                      ],
                    ),
                    if (onTap != null) ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppColors.border),
                      const SizedBox(height: 10),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Lihat detail & komentar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 13,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Fungsi pintar untuk memuat gambar dari internet atau server lokal
  Widget _buildImage(String? token) {
    final imageUrl = log.photoUrl!;

    return Stack(
      children: [
        AuthNetworkImage(
          url: imageUrl,
          token: token,
          height: 215,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: AppColors.gold, size: 15),
                const SizedBox(width: 4),
                Text(
                  log.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LikeAction extends StatefulWidget {
  const _LikeAction({required this.log});
  final FoodLog log;

  @override
  State<_LikeAction> createState() => _LikeActionState();
}

class _LikeActionState extends State<_LikeAction> {
  late bool _liked = widget.log.isLiked;
  late int _count = widget.log.likesCount;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      final result = _liked
          ? await api.unlikeFoodLog(widget.log.id)
          : await api.likeFoodLog(widget.log.id);
      if (!mounted) return;
      setState(() {
        _liked = result['liked'] == true;
        _count = (result['likes_count'] as num?)?.toInt() ?? _count;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: _busy ? null : _toggle,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(_liked ? Icons.favorite : Icons.favorite_border,
                    color: _liked ? Colors.redAccent : AppColors.muted),
          ),
          Text('$_count suka', style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
        ],
      );
}

class _BookmarkAction extends StatefulWidget {
  const _BookmarkAction({required this.log, this.onChanged});
  final FoodLog log;
  final ValueChanged<bool>? onChanged;

  @override
  State<_BookmarkAction> createState() => _BookmarkActionState();
}

class _BookmarkActionState extends State<_BookmarkAction> {
  late bool _bookmarked = widget.log.isBookmarked;
  bool _busy = false;

  @override
  void didUpdateWidget(covariant _BookmarkAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.log.id != widget.log.id ||
        oldWidget.log.isBookmarked != widget.log.isBookmarked) {
      _bookmarked = widget.log.isBookmarked;
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = context.read<ApiClient>();
      final result = _bookmarked
          ? await api.unbookmarkFoodLog(widget.log.id)
          : await api.bookmarkFoodLog(widget.log.id);
      if (!mounted) return;
      final nextState = result['bookmarked'] == true;
      setState(() => _bookmarked = nextState);
      widget.onChanged?.call(nextState);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextState
                ? 'Disimpan ke koleksi bookmark'
                : 'Dihapus dari koleksi bookmark',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _bookmarked ? 'Hapus dari bookmark' : 'Simpan ke bookmark',
      visualDensity: VisualDensity.compact,
      onPressed: _busy ? null : _toggle,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              _bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _bookmarked ? AppColors.accent : AppColors.muted,
            ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              rating >= i
                  ? Icons.star_rounded
                  : (rating >= i - 0.5
                      ? Icons.star_half_rounded
                      : Icons.star_border_rounded),
              size: 17,
              color: AppColors.gold,
            ),
          const SizedBox(width: 6),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
              color: Color(0xFFB37400),
            ),
          ),
        ],
      ),
    );
  }
}
