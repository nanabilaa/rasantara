import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_network_image.dart';
import 'catat_rasa_screen.dart';
import 'photo_editor_screen.dart';
import 'profile_screen.dart';

class DetailFoodLogScreen extends StatefulWidget {
  final int foodLogId;
  const DetailFoodLogScreen({super.key, required this.foodLogId});

  @override
  State<DetailFoodLogScreen> createState() => _DetailFoodLogScreenState();
}

class _DetailFoodLogScreenState extends State<DetailFoodLogScreen> {
  final _commentCtrl = TextEditingController();
  FoodLog? _log;
  List<dynamic> _comments = [];
  bool _isLoading = true;
  bool _submitting = false;
  bool _isUpdatingPhoto = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final api = context.read<ApiClient>();
      final detail = await api.getFoodLogDetail(widget.foodLogId);
      final comments = await api.getComments(widget.foodLogId);
      if (!mounted) return;
      setState(() {
        _log = FoodLog.fromJson(detail['data'] ?? detail);
        _comments = comments['data'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      await context.read<ApiClient>().postComment(widget.foodLogId, text);
      _commentCtrl.clear();
      await _fetchData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editComment(Map<String, dynamic> comment) async {
    final controller = TextEditingController(text: comment['content']?.toString() ?? comment['body']?.toString() ?? '');
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit komentar'),
        content: TextField(controller: controller, autofocus: true, maxLength: 2000, maxLines: 4),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (updated == null || updated.isEmpty) return;
    try {
      await context.read<ApiClient>().updateComment((comment['id'] as num).toInt(), updated);
      await _fetchData();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _deleteComment(Map<String, dynamic> comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus komentar?'),
        content: const Text('Komentar ini akan dihapus dari postingan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await context.read<ApiClient>().deleteComment((comment['id'] as num).toInt());
      await _fetchData();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_log == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Cerita')),
        body: const Center(child: Text('Data tidak ditemukan')),
      );
    }

    final log = _log!;
    final token = context.read<ApiClient>().token;
    final currentUserId = context.read<AuthProvider>().user?.id;
    final isOwner = currentUserId != null && currentUserId == log.userId;
    final authorInitial =
        log.authorName.isNotEmpty ? log.authorName[0].toUpperCase() : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Cerita',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Edit Postingan',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final updated = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => CatatRasaScreen(existingLog: log),
                  ),
                );
                if (updated == true && mounted) {
                  await _fetchData();
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (log.photoUrl != null && log.photoUrl!.isNotEmpty)
                          _buildHeroPhoto(log.photoUrl!, token, isOwner: isOwner),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: log.userId > 0
                                          ? () => Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) => ProfileScreen(
                                                    userId: log.userId,
                                                  ),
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
                                                colors: [
                                                  AppColors.accent,
                                                  AppColors.gold,
                                                ],
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: SizedBox(
                                                width: 32,
                                                height: 32,
                                                child: (log.authorAvatarUrl !=
                                                            null &&
                                                        log.authorAvatarUrl!
                                                            .isNotEmpty)
                                                    ? AuthNetworkImage(
                                                        url: log
                                                            .authorAvatarUrl!,
                                                        token: token,
                                                        width: 32,
                                                        height: 32,
                                                        fit: BoxFit.cover,
                                                      )
                                                    : CircleAvatar(
                                                        radius: 16,
                                                        backgroundColor:
                                                            AppColors.field,
                                                        child: Text(
                                                          authorInitial,
                                                          style:
                                                              const TextStyle(
                                                            color: AppColors
                                                                .primary,
                                                            fontWeight:
                                                                FontWeight.w700,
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
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  log.authorName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                Text(
                                                  '@${log.authorUsername} · ${log.eatenAtLabel}',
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
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.gold
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          color: AppColors.gold,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          log.rating.toStringAsFixed(1),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                            color: AppColors.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                log.foodName,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              if (log.placeName != null &&
                                  log.placeName!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 16,
                                      color: AppColors.accent,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        log.placeName!,
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (log.review != null &&
                                  log.review!.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    log.review!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.55,
                                      color: AppColors.text,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Text(
                        'Komentar',
                        style: TextStyle(
                          fontSize: 16,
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
                          '${_comments.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_comments.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 36,
                            color: AppColors.muted,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Belum ada komentar. Jadilah yang pertama!',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._comments.map((c) {
                      final userName = c['user']?['name']?.toString() ?? '';
                      final commentUserId = (c['user_id'] as num?)?.toInt() ?? (c['user']?['id'] as num?)?.toInt();
                      final currentUserId = context.read<AuthProvider>().user?.id;
                      final isMine = commentUserId != null && commentUserId == currentUserId;
                      final initial = userName.isNotEmpty
                          ? userName[0].toUpperCase()
                          : '?';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 17,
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
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userName.isNotEmpty ? userName : 'Pengguna',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    c['content']?.toString() ?? c['body']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.4,
                                      color: AppColors.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isMine)
                              PopupMenuButton<String>(
                                onSelected: (action) async {
                                  if (action == 'edit') await _editComment(c);
                                  if (action == 'delete') await _deleteComment(c);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                                ],
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submitComment(),
                      decoration: InputDecoration(
                        hintText: 'Tulis komentar...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.accent,
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : IconButton(
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: _submitComment,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editUploadedPhoto(FoodLog log) async {
    final photoUrl = log.photoUrl;
    if (photoUrl == null || photoUrl.isEmpty || _isUpdatingPhoto) return;

    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isUpdatingPhoto = true);
    try {
      final sourceBytes = await api.fetchImageBytes(photoUrl);
      if (!mounted) return;

      setState(() => _isUpdatingPhoto = false);
      final editedBytes = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => PhotoEditorScreen(initialBytes: sourceBytes),
        ),
      );
      if (editedBytes == null || !mounted) return;

      setState(() => _isUpdatingPhoto = true);
      final editedFile = XFile.fromData(
        editedBytes,
        name: 'food_edited_${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
      );
      await api.updateFoodLogPhoto(id: log.id, photo: editedFile);
      await _fetchData();
      messenger.showSnackBar(
        const SnackBar(content: Text('Foto makanan berhasil diperbarui')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengedit foto: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingPhoto = false);
    }
  }

  Widget _buildHeroPhoto(String imageUrl, String? token, {bool isOwner = false}) {
    return Stack(
      children: [
        AuthNetworkImage(
          url: imageUrl,
          token: token,
          height: 240,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
        if (isOwner)
          Positioned(
            top: 12,
            right: 12,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _isUpdatingPhoto ? null : () => _editUploadedPhoto(_log!),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isUpdatingPhoto)
                      const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else
                      const Icon(Icons.tune_rounded,
                          size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      _isUpdatingPhoto ? 'Menyimpan...' : 'Edit Foto',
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
          ),
      ],
    );
  }
}
