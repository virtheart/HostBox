import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../../core/format.dart';
import '../widgets/page_scaffold.dart';
import '../theme/app_icons.dart';

/// 通知：部署结果、失败提醒等。点一条就标为已读。
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _read(WidgetRef ref, NotificationInfo n) async {
    if (n.read) return;
    final api = ref.read(apiProvider);
    if (api == null) return;
    await api.markNotificationRead(n.id);
    ref.invalidate(notificationsProvider);
  }

  Future<void> _readAll(WidgetRef ref) async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    await api.markAllNotificationsRead();
    ref.invalidate(notificationsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final items = notifications.valueOrNull ?? const <NotificationInfo>[];
    final unread = items.where((n) => !n.read).length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: '通知',
        subtitle: unread == 0 ? '没有未读通知' : '$unread 条未读',
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => _readAll(ref),
              child: const Text('全部已读'),
            ),
        ],
        onRefresh: () async => ref.invalidate(notificationsProvider),
        child: notifications.when(
          loading: () => const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => StateHint(
            message: '$e',
            onRetry: () => ref.invalidate(notificationsProvider),
          ),
          data: (list) => list.isEmpty
              ? const StateHint(message: '还没有通知。部署或停止项目后，结果会出现在这里。')
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final n = list[i];
                    final ok = n.title.endsWith('成功');
                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _read(ref, n),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color:
                                    (ok ? AppColors.okInk : AppColors.dangerInk)
                                        .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: AppIcon(
                                ok ? AppIcons.check : AppIcons.alert,
                                size: 18,
                                color: ok
                                    ? AppColors.okInk
                                    : AppColors.dangerInk,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: n.read
                                                ? FontWeight.w500
                                                : FontWeight.w700,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ),
                                      if (!n.read)
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            color: AppColors.accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    n.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    relativeTime(n.createdAt.toIso8601String()),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.inkFaint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
