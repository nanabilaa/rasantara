import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<dynamic> _notifs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifs();
  }

  Future<void> _fetchNotifs() async {
    try {
      final res = await context.read<ApiClient>().getNotifications();
      if (!mounted) return;
      setState(() {
        _notifs = res['data'] ?? [];
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_notifs.isNotEmpty)
            TextButton(
              onPressed: () async {
                await context.read<ApiClient>().markAllNotifsRead();
                _fetchNotifs();
              },
              child: const Text(
                'Baca Semua',
                style: TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchNotifs,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _notifs.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 110),
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 68,
                        color: AppColors.muted.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Belum ada notifikasi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Aktivitas komentar dan pengikut baru\nakan muncul di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _notifs.length,
                    itemBuilder: (ctx, i) {
                      final n = _notifs[i];
                      final isUnread = n['read_at'] == null;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isUnread
                              ? AppColors.accentSoft.withValues(alpha: 0.65)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isUnread
                                ? AppColors.accent.withValues(alpha: 0.35)
                                : AppColors.border,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: isUnread
                                ? AppColors.accent
                                : AppColors.field,
                            child: Icon(
                              Icons.notifications_rounded,
                              size: 20,
                              color:
                                  isUnread ? Colors.white : AppColors.primary,
                            ),
                          ),
                          title: Text(
                            n['title']?.toString() ?? 'Notifikasi',
                            style: TextStyle(
                              fontWeight:
                                  isUnread ? FontWeight.w700 : FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              n['message']?.toString() ?? '',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: AppColors.muted,
                            ),
                            onPressed: () async {
                              await context
                                  .read<ApiClient>()
                                  .deleteNotification(n['id']);
                              _fetchNotifs();
                            },
                          ),
                          onTap: () async {
                            await context
                                .read<ApiClient>()
                                .markNotifRead(n['id']);
                            _fetchNotifs();
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
