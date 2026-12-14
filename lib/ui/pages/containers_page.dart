import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/container_logs_sheet.dart';
import '../widgets/container_sheet.dart';
import '../widgets/page_scaffold.dart';

/// 容器：三层信息（身份状态 / 实时占用 / 网络与生命周期），操作按风险分级。
class ContainersPage extends ConsumerStatefulWidget {
  const ContainersPage({super.key});

  @override
  ConsumerState<ContainersPage> createState() => _ContainersPageState();
}

class _ContainersPageState extends ConsumerState<ContainersPage> {
  List<ContainerInfo> _items = [];
  Map<String, ContainerStat> _stats = const {};
  bool _loading = true;
  bool _all = true;
  bool _inFlight = false;
  String? _error;
  String? _busyId;
  String? _busyAction;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// [silent] 为 true 时是心跳刷新：不清空列表、不转圈，拿到新数据直接替换。
  Future<void> _load({bool silent = false}) async {
    if (_inFlight) return;
    _inFlight = true;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final api = ref.read(apiProvider);
      if (api == null) return;
      // 列表和实时占用并发拉，两个请求都失败才算失败。
      final results = await Future.wait<Object?>([
        api.containers(all: _all),
        api
            .containerStats(all: _all)
            .catchError((_) => <String, ContainerStat>{}),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0]! as List<ContainerInfo>;
        _stats = results[1]! as Map<String, ContainerStat>;
        _error = null;
      });
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    } finally {
      _inFlight = false;
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _action(ContainerInfo c, String action) async {
    // 停止会中断服务，先问一句再说，避免误触。
    if (action == 'stop') {
      final ok = await _confirmStop(c);
      if (ok != true) return;
    }
    setState(() {
      _busyId = c.id;
      _busyAction = action;
    });
    try {
      await ref.read(apiProvider)!.containerAction(c.id, action);
      if (!mounted) return;
      _toast('${c.name}：${_actionLabel(action)}完成');
      await _load();
    } catch (e) {
      if (mounted) _toast('$e');
    } finally {
      if (mounted) {
        setState(() {
          _busyId = null;
          _busyAction = null;
        });
      }
    }
  }

  String _actionLabel(String action) => switch (action) {
    'start' => '已启动',
    'stop' => '已停止',
    'restart' => '已重启',
    'pause' => '已暂停',
    'unpause' => '已恢复',
    _ => '操作',
  };

  Future<bool?> _confirmStop(ContainerInfo c) => showDialog<bool>(
    context: context,
    barrierColor: AppColors.ink.withValues(alpha: 0.42),
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.dangerFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const AppIcon(
                    AppIcons.power,
                    size: 18,
                    color: AppColors.dangerInk,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    '停止这个容器？',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${c.name} 停止后服务会立刻中断，直到你重新启动它。',
              style: const TextStyle(
                fontSize: 13,
                height: 1.6,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.canvas,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.dangerInk,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      '停止',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _openDetail(ContainerInfo c) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ContainerSheet(container: c, onChanged: () => _load()),
    );
    await _load();
  }

  Future<void> _openLogs(ContainerInfo c) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ContainerLogsSheet(id: c.id, name: c.name),
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    // 切换服务器后重新拉这一台的容器。
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) _load();
    });
    // 定时心跳：静默刷新，不打断正在看的列表。
    ref.listen(heartbeatProvider, (prev, next) {
      if (prev != next) _load(silent: true);
    });
    final running = _items.where((c) => c.running).length;
    return TabPage(
      title: '容器',
      subtitle: _all ? '共 ${_items.length} 个，$running 个运行中' : '$running 个运行中',
      actions: [
        _FilterToggle(
          all: _all,
          onChanged: (all) {
            setState(() => _all = all);
            _load();
          },
        ),
      ],
      onRefresh: _load,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null)
            StateHint(message: _error!, onRetry: _load)
          else if (_loading && _items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_items.isEmpty)
            StateHint(message: _all ? '服务器上还没有容器' : '没有正在运行的容器')
          else
            for (var i = 0; i < _items.length; i++) ...[
              _ContainerCard(
                item: _items[i],
                stat: _stats[_items[i].id],
                busy: _busyId == _items[i].id,
                busyAction: _busyId == _items[i].id ? _busyAction : null,
                onAction: (action) => _action(_items[i], action),
                onTap: () => _openDetail(_items[i]),
                onLogs: () => _openLogs(_items[i]),
                onMore: () => _openDetail(_items[i]),
              ),
              if (i != _items.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

/// 顶部「全部 / 运行中」：柔和胶囊，不做黑色描边。
class _FilterToggle extends StatelessWidget {
  const _FilterToggle({required this.all, required this.onChanged});

  final bool all;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x0F000000)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _seg('全部', all, () => onChanged(true)),
          _seg('运行中', !all, () => onChanged(false)),
        ],
      ),
    );
  }

  Widget _seg(String label, bool selected, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: selected ? AppColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x122B241B),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? AppColors.ink : AppColors.inkMuted,
        ),
      ),
    ),
  );
}

const _num = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
);

class _ContainerCard extends StatelessWidget {
  const _ContainerCard({
    required this.item,
    required this.stat,
    required this.busy,
    required this.busyAction,
    required this.onAction,
    required this.onTap,
    required this.onLogs,
    required this.onMore,
  });

  final ContainerInfo item;

  /// 实时占用，后端暂时拿不到时为 null。
  final ContainerStat? stat;
  final bool busy;
  final String? busyAction;
  final VoidCallback onTap;
  final ValueChanged<String> onAction;
  final VoidCallback onLogs;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final (fill, ink, label) = switch (item.state) {
      'running' => (AppColors.okFill, AppColors.okInk, '运行中'),
      'exited' => (AppColors.dangerFill, AppColors.dangerInk, '已停止'),
      'paused' => (AppColors.warnFill, AppColors.warnInk, '已暂停'),
      _ => (
        AppColors.infoFill,
        AppColors.infoInk,
        item.state.isEmpty ? '未知' : item.state,
      ),
    };
    final shortId = item.id.length > 10 ? item.id.substring(0, 10) : item.id;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x0D000000)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A2B241B),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 第一层：身份 + 状态，ID 收到头部右侧当次要信息。
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.image,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      shortId,
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.inkFaint,
                        fontFamily: 'monospace',
                      ).merge(_num),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 11),
            // 第二层：监控指标，独立一条指标条。
            _MetricBar(stat: stat, running: item.running),
            const SizedBox(height: 10),
            // 第三层：网络与生命周期，紧凑两行。
            _MetaRow(
              icon: AppIcons.network,
              text: item.ip.isEmpty ? '未分配 IP' : item.ip,
              mono: true,
            ),
            if (item.ports.isNotEmpty) ...[
              const SizedBox(height: 5),
              _MetaRow(
                icon: AppIcons.globe,
                text: item.ports.map((p) => p.text).join('  ·  '),
                mono: true,
              ),
            ],
            if (item.statusText.isNotEmpty || item.status.isNotEmpty) ...[
              const SizedBox(height: 5),
              _MetaRow(
                icon: AppIcons.clock,
                text: item.statusText.isNotEmpty
                    ? item.statusText
                    : item.status,
              ),
            ],
            const SizedBox(height: 11),
            Row(
              children: [
                if (item.running) ...[
                  _MiniButton(
                    label: '重启',
                    busy: busy && busyAction == 'restart',
                    onTap: () => onAction('restart'),
                  ),
                  const SizedBox(width: 8),
                  _MiniButton(
                    label: busy && busyAction == 'stop' ? '正在停止…' : '停止',
                    danger: true,
                    busy: busy && busyAction == 'stop',
                    onTap: () => onAction('stop'),
                  ),
                ] else
                  _MiniButton(
                    label: busy && busyAction == 'start' ? '正在启动…' : '启动',
                    accent: true,
                    busy: busy && busyAction == 'start',
                    onTap: () => onAction('start'),
                  ),
                const Spacer(),
                _LinkButton(
                  icon: AppIcons.terminal,
                  label: '日志',
                  onTap: onLogs,
                ),
                const SizedBox(width: 14),
                _LinkButton(icon: AppIcons.more, label: '更多', onTap: onMore),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 一条浅底指标条：CPU / 内存 / 网络上下行。
class _MetricBar extends StatelessWidget {
  const _MetricBar({required this.stat, required this.running});

  final ContainerStat? stat;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final s = stat;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _cell('CPU', s == null ? '—' : formatPercent(s.cpu)),
          _divider(),
          _cell(
            '内存',
            s == null ? '—' : formatBytes(s.mem),
          ),
          _divider(),
          _cell(
            '网络',
            s == null ? '—' : '↑${formatRate(s.netTx)}  ↓${formatRate(s.netRx)}',
            flex: 2,
          ),
        ],
      ),
    );
  }

  Widget _cell(String label, String value, {int flex = 1}) => Expanded(
    flex: flex,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ).merge(_num),
        ),
      ],
    ),
  );

  Widget _divider() => Container(
    width: 1,
    height: 22,
    margin: const EdgeInsets.symmetric(horizontal: 9),
    color: const Color(0x11000000),
  );
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
    this.mono = false,
  });

  final AppIconData icon;
  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIcon(icon, size: 13, color: AppColors.inkFaint),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.inkMuted,
              fontFeatures: mono ? const [FontFeature.tabularFigures()] : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.onTap,
    this.busy = false,
    this.accent = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool busy;
  final bool accent;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? AppColors.dangerInk
        : (accent ? AppColors.accent : AppColors.ink);
    return SizedBox(
      height: 30,
      child: OutlinedButton(
        onPressed: busy ? null : onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          disabledForegroundColor: color.withValues(alpha: 0.55),
          backgroundColor: danger ? AppColors.dangerFill : Colors.transparent,
          side: BorderSide(
            color: danger
                ? AppColors.dangerInk.withValues(alpha: 0.22)
                : (accent ? AppColors.accent : AppColors.line),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: busy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 11,
                    height: 11,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.6,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(label, style: const TextStyle(fontSize: 10.5)),
                ],
              )
            : Text(label, style: const TextStyle(fontSize: 10.5)),
      ),
    );
  }
}

/// 卡片右下角的弱化文字动作：日志 / 更多。
class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon, size: 14, color: AppColors.inkMuted),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}