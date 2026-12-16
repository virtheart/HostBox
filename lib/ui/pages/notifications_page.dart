import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';

/// 通知中心：告警、部署任务、系统事件都在这里，可以按类型筛、只看未读。
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  static const _kinds = <PillOption<String>>[
    PillOption('', '全部'),
    PillOption('alert', '告警'),
    PillOption('job', '任务'),
    PillOption('system', '系统'),
  ];

  String _kind = '';
  bool _unreadOnly = false;
  List<NotificationInfo> _items = const [];
  NotificationCounts _counts = const NotificationCounts();
  bool _loading = true;
  bool _loaded = false;
  String? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    final api = ref.read(apiProvider);
    if (api == null) return;
    final seq = ++_seq;
    if (!silent) setState(() => _loading = true);
    try {
      final page = await api.notificationsPage(
        kind: _kind,
        unreadOnly: _unreadOnly,
      );
      if (!mounted || seq != _seq) return;
      setState(() {
        _items = page.items;
        _counts = page.counts;
        _loaded = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted && seq == _seq) {
        setState(() {
          _loaded = true;
          _loading = false;
        });
      }
    }
  }

  void _switch(String kind) {
    if (kind == _kind) return;
    setState(() {
      _kind = kind;
    });
    _load(silent: true);
  }

  void _toggleUnread() {
    setState(() {
      _unreadOnly = !_unreadOnly;
    });
    _load(silent: true);
  }

  Future<void> _read(NotificationInfo n) async {
    if (n.read) return;
    await ref.read(apiProvider)?.markNotificationRead(n.id);
    unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
    await _load(silent: true);
  }

  Future<void> _markUnread(NotificationInfo n) async {
    await ref.read(apiProvider)?.markNotificationUnread(n.id);
    unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
    await _load(silent: true);
  }

  Future<void> _readAll() async {
    await ref.read(apiProvider)?.markAllNotificationsRead();
    unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
    await _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final unread = _counts.all.unread;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: TabPage(
        showBack: true,
        title: '通知',
        subtitle: _counts.all.total == 0
            ? '部署、告警、备份的结果都会记在这里'
            : '${_counts.all.total} 条 · ${unread > 0 ? '$unread 条未读' : '都已读完'}',
        actions: [
          if (unread > 0)
            GestureDetector(
              onTap: _readAll,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '全部已读',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
        ],
        onRefresh: () => _load(silent: true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedPills<String>(
              value: _kind,
              options: _kinds,
              onChanged: _switch,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        for (final k in const [
                          ('alert', '告警'),
                          ('job', '任务'),
                          ('system', '系统'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: _KindStat(
                              label: k.$2,
                              count: _counts.of(k.$1),
                              active: _kind == k.$1,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _toggleUnread,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _unreadOnly ? AppColors.ink : AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        AppIcon(
                          AppIcons.bell,
                          size: 12,
                          color: _unreadOnly
                              ? AppColors.onAccent
                              : AppColors.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '只看未读',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: _unreadOnly
                                ? AppColors.onAccent
                                : AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_error != null)
              StateHint(message: _error!, onRetry: () => _load())
            else if (_loading && !_loaded)
              const SkeletonRows(count: 5)
            else if (_items.isEmpty)
              StateHint(
                message: _unreadOnly
                    ? '没有未读通知，切到「全部」看看历史记录'
                    : _kind.isEmpty
                    ? '还没有通知。部署、告警、备份的结果会出现在这里。'
                    : '这一类还没有通知',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final n = _items[i];
                  return _NoticeCard(
                    n: n,
                    onRead: () => _read(n),
                    onUnread: () => _markUnread(n),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _KindStat extends StatelessWidget {
  const _KindStat({
    required this.label,
    required this.count,
    required this.active,
  });

  final String label;
  final NotificationCount count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: active ? AppColors.ink : AppColors.inkFaint,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          '${count.total}',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkMuted,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        if (count.unread > 0) ...[
          const SizedBox(width: 3),
          Text(
            '· ${count.unread} 未读',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.accent,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.n,
    required this.onRead,
    required this.onUnread,
  });

  final NotificationInfo n;
  final VoidCallback onRead;
  final VoidCallback onUnread;

  /// 告警用橙色，系统用蓝色，任务按成功/失败给绿或红。
  ({Color ink, Color fill, AppIconData icon, String label}) get _style {
    switch (n.kind) {
      case 'alert':
        return (
          ink: AppColors.warnInk,
          fill: AppColors.warnFill,
          icon: AppIcons.alert,
          label: '告警',
        );
      case 'system':
        return (
          ink: AppColors.infoInk,
          fill: AppColors.infoFill,
          icon: AppIcons.info,
          label: '系统',
        );
      default:
        final t = n.title;
        final isFail =
            t.contains('失败') || t.contains('异常') || t.contains('错误');
        final isInProgress = t.startsWith('开始') || t.startsWith('正在');
        final isWarn =
            !isInProgress &&
            (t.contains('删除') || t.contains('移除') || t.contains('停止'));
        return (
          ink: isFail
              ? AppColors.dangerInk
              : isInProgress
              ? AppColors.infoInk
              : isWarn
              ? AppColors.warnInk
              : AppColors.okInk,
          fill: isFail
              ? AppColors.dangerFill
              : isInProgress
              ? AppColors.infoFill
              : isWarn
              ? AppColors.warnFill
              : AppColors.okFill,
          icon: isFail
              ? AppIcons.alert
              : isWarn || isInProgress
              ? AppIcons.info
              : AppIcons.check,
          label: '任务',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _style;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onRead,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: s.fill, shape: BoxShape.circle),
              child: AppIcon(s.icon, size: 18, color: s.ink),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: s.fill,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          s.label,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: s.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          n.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: n.read
                                ? FontWeight.w500
                                : FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      if (!n.read)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(left: 4),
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
                      fontSize: 11.5,
                      height: 1.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        relativeTime(n.createdAt.toIso8601String()),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkFaint,
                        ),
                      ),
                      const Spacer(),
                      if (n.read)
                        GestureDetector(
                          onTap: onUnread,
                          behavior: HitTestBehavior.opaque,
                          child: const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Text(
                              '标为未读',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.inkFaint,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
