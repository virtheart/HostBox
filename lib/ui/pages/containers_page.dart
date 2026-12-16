import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_toast.dart';
import '../widgets/container_exec_sheet.dart';
import '../widgets/container_logs_sheet.dart';
import '../widgets/container_sheet.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/segmented_pills.dart';
import '../widgets/skeletons.dart';
import 'images_page.dart';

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
  bool _loaded = false;
  bool _all = true;
  bool _inFlight = false;
  String? _error;
  String? _busyId;
  String? _busyAction;
  bool _batchBusy = false;

  /// 截图用：`--dart-define=HB_OPEN_CONTAINER=true` 自动打开第一个容器的详情，
  /// 模拟器点不了屏幕，只能从这里直达。
  static const _openFirst = bool.fromEnvironment('HB_OPEN_CONTAINER');

  @override
  void initState() {
    super.initState();
    _load();
    if (_openFirst) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(seconds: 3));
        if (mounted && _items.isNotEmpty) await _openDetail(_items.first);
      });
    }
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
        _loaded = true;
        _error = null;
      });
    } catch (e) {
      if (mounted && !silent) setState(() => _error = '$e');
    } finally {
      _inFlight = false;
      if (mounted) {
        setState(() {
          _loaded = true;
          if (!silent) _loading = false;
        });
      }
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
      await _load(silent: true);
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

  Future<bool?> _confirmStop(ContainerInfo c) => showAppConfirmDialog(
    context,
    title: '停止这个容器？',
    message: '${c.name} 停止后服务会立刻中断，直到你重新启动它。',
    confirmLabel: '停止',
    icon: AppIcons.power,
    tone: AppDialogTone.danger,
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

  /// 卡片「更多」：详情、日志、暂停/恢复、重建、删除收进一个动作面板，
  /// 卡片本身只留高频的启停和日志。
  Future<void> _openMore(ContainerInfo c) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _MoreSheet(container: c),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'detail':
        await _openDetail(c);
      case 'logs':
        await _openLogs(c);
      case 'exec':
        await _openExec(c);
      case 'pause':
      case 'unpause':
        await _action(c, action);
      case 'recreate':
        await _recreate(c);
      case 'delete':
        await _delete(c);
    }
  }

  Future<void> _openExec(ContainerInfo c) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ContainerExecSheet(id: c.id, name: c.name),
    );
  }

  Future<void> _recreate(ContainerInfo c) async {
    final ok = await _ask(
      title: '重建这个容器？',
      message:
          '会用同一份配置新建一个同名容器，端口、挂载和环境变量都保留，旧容器随后删除。'
          '镜像有新版本时，这是让它生效的方式。',
      confirmLabel: '开始重建',
      icon: AppIcons.refresh,
      danger: false,
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busyId = c.id;
      _busyAction = 'recreate';
    });
    try {
      await ref.read(apiProvider)!.recreateContainer(c.id);
      if (!mounted) return;
      _toast('${c.name}：已按原配置重建');
      await _load();
    } catch (e) {
      if (mounted) _toast('${c.name}：$e');
    } finally {
      if (mounted) {
        setState(() {
          _busyId = null;
          _busyAction = null;
        });
      }
    }
  }

  Future<void> _delete(ContainerInfo c) async {
    final ok = await _ask(
      title: '删除这个容器？',
      message: '删除不可恢复。容器里的临时数据会一起消失，挂载出来的目录不受影响。',
      confirmLabel: '确认删除',
      icon: AppIcons.delete,
    );
    if (ok != true || !mounted) return;
    setState(() {
      _busyId = c.id;
      _busyAction = 'delete';
    });
    try {
      await ref.read(apiProvider)!.deleteContainer(c.id);
      if (!mounted) return;
      _toast('${c.name}：已删除');
      await _load();
    } catch (e) {
      if (mounted) _toast('${c.name}：$e');
    } finally {
      if (mounted) {
        setState(() {
          _busyId = null;
          _busyAction = null;
        });
      }
    }
  }

  /// 统一的二次确认弹窗：左侧图标块 + 标题 + 说明 + 通栏两枚按钮。
  Future<bool?> _ask({
    required String title,
    required String message,
    required String confirmLabel,
    required AppIconData icon,
    bool danger = true,
  }) => showAppConfirmDialog(
    context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    icon: icon,
    tone: danger ? AppDialogTone.danger : AppDialogTone.accent,
  );

  Future<void> _openBatchMenu() async {
    final runningCount = _items.where((c) => c.running).length;
    final stoppedCount = _items.where((c) => !c.running).length;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '批量操作容器',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              _BatchItem(
                icon: AppIcons.stopCircle,
                label: '停止所有运行中容器',
                hint: runningCount > 0 ? '将停止 $runningCount 个容器' : '没有运行中的容器',
                enabled: runningCount > 0 && !_batchBusy,
                onTap: () => Navigator.pop(ctx, 'stopAll'),
              ),
              _BatchItem(
                icon: AppIcons.delete,
                label: '清理所有已停止容器',
                hint: stoppedCount > 0 ? '将移除 $stoppedCount 个已停止容器' : '没有已停止的容器',
                enabled: stoppedCount > 0 && !_batchBusy,
                onTap: () => Navigator.pop(ctx, 'pruneStopped'),
              ),
              _BatchItem(
                icon: AppIcons.delete,
                label: '强制删除所有容器',
                hint: '将强制移除全部 ${_items.length} 个容器（含运行中）',
                danger: true,
                enabled: _items.isNotEmpty && !_batchBusy,
                onTap: () => Navigator.pop(ctx, 'removeAll'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    final api = ref.read(apiProvider);
    if (api == null) return;

    final (title, msg, confirm, danger) = switch (action) {
      'stopAll' => (
        '停止所有容器？',
        '确定停止全部 $runningCount 个运行中的容器吗？',
        '确认停止全部',
        true,
      ),
      'pruneStopped' => (
        '清理已停止容器？',
        '确定移除全部 $stoppedCount 个已停止的容器吗？',
        '确认清理',
        true,
      ),
      _ => (
        '强制删除所有容器？',
        '确定强制删除全部 ${_items.length} 个容器（含运行中容器）吗？删除后无法恢复！',
        '确认强制删除',
        true,
      ),
    };
    final ok = await _ask(
      title: title,
      message: msg,
      confirmLabel: confirm,
      icon: action == 'stopAll' ? AppIcons.power : AppIcons.delete,
      danger: danger,
    );
    if (ok != true || !mounted) return;
    setState(() => _batchBusy = true);
    try {
      if (action == 'stopAll') {
        final r = await api.stopAllContainers();
        if (!mounted) return;
        _toast('已停止 ${r['stopped'] ?? 0} 个容器');
      } else if (action == 'pruneStopped') {
        final r = await api.removeAllContainers(stoppedOnly: true);
        if (!mounted) return;
        _toast('已清理 ${r['removed'] ?? 0} 个已停止容器');
      } else {
        final r = await api.removeAllContainers(force: true);
        if (!mounted) return;
        _toast('已删除 ${r['removed'] ?? 0} 个容器');
      }
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      await _load(silent: true);
    } catch (e) {
      if (mounted) _toast('$e');
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    AppToast.show(context, message);
  }

  @override
  Widget build(BuildContext context) {
    // 切换服务器后重新拉这一台的容器。
    ref.listen(apiProvider, (prev, next) {
      if (prev != next) {
        setState(() => _loaded = false);
        _load();
      }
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
        IconButton(
          tooltip: '镜像',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const ImagesPage())),
          icon: const AppIcon(AppIcons.layers, color: AppColors.ink),
        ),
        if (_items.isNotEmpty)
          IconButton(
            tooltip: '批量操作',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: _batchBusy ? null : _openBatchMenu,
            icon: const AppIcon(AppIcons.more, color: AppColors.ink),
          ),
      ],
      onRefresh: () => _load(silent: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedPills<bool>(
            value: _all,
            options: const [PillOption(true, '全部'), PillOption(false, '运行中')],
            onChanged: (all) {
              setState(() => _all = all);
              _load(silent: true);
            },
          ),
          const SizedBox(height: 12),
          if (_error != null)
            StateHint(message: _error!, onRetry: _load)
          else if (_loading && !_loaded)
            const SkeletonContainerCards()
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
                onMore: () => _openMore(_items[i]),
              ),
              if (i != _items.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

const _num = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

class _BatchItem extends StatelessWidget {
  const _BatchItem({
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
    this.enabled = true,
    this.danger = false,
  });

  final AppIconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;
  final bool enabled;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final iconColor = !enabled
        ? AppColors.inkFaint
        : danger
            ? AppColors.dangerInk
            : AppColors.accent;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              AppIcon(icon, size: 19, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: danger && enabled ? AppColors.dangerInk : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const AppIcon(
                AppIcons.chevronRight,
                size: 13,
                color: AppColors.inkFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContainerCard extends StatefulWidget {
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
  State<_ContainerCard> createState() => _ContainerCardState();
}

class _ContainerCardState extends State<_ContainerCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final stat = widget.stat;
    final busy = widget.busy;
    final busyAction = widget.busyAction;
    final onAction = widget.onAction;
    final onLogs = widget.onLogs;
    final onMore = widget.onMore;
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
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x0D000000)),
            boxShadow: [
              BoxShadow(
                color: _pressed
                    ? const Color(0x052B241B)
                    : const Color(0x0A2B241B),
                blurRadius: _pressed ? 8 : 16,
                offset: Offset(0, _pressed ? 2 : 6),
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            shortId,
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.inkFaint,
                              fontFamily: 'monospace',
                            ).merge(_num),
                          ),
                          const AppIcon(
                            AppIcons.chevronRight,
                            size: 11,
                            color: AppColors.inkFaint,
                          ),
                        ],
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
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (item.running) ...[
                          _MiniButton(
                            label: '重启',
                            busy: busy && busyAction == 'restart',
                            onTap: () => onAction('restart'),
                          ),
                          _MiniButton(
                            label: busy && busyAction == 'stop' ? '停止中…' : '停止',
                            danger: true,
                            busy: busy && busyAction == 'stop',
                            onTap: () => onAction('stop'),
                          ),
                        ] else
                          _MiniButton(
                            label:
                                busy && busyAction == 'start' ? '启动中…' : '启动',
                            accent: true,
                            busy: busy && busyAction == 'start',
                            onTap: () => onAction('start'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _LinkButton(
                    icon: AppIcons.terminal,
                    label: '日志',
                    onTap: onLogs,
                  ),
                  const SizedBox(width: 10),
                  _LinkButton(icon: AppIcons.more, label: '更多', onTap: onMore),
                ],
              ),
            ],
          ),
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
          _cell('内存', s == null ? '—' : formatBytes(s.mem)),
          _divider(),
          _cell(
            '网络',
            s == null
                ? '—'
                : '↑${formatRate(s.netTx)}  ↓${formatRate(s.netRx)}',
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
    margin: const EdgeInsets.symmetric(horizontal: 7),
    color: const Color(0x11000000),
  );
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text, this.mono = false});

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

/// 容器「更多」动作面板：把低频但重要的操作收在一处，
/// 危险操作（删除）单独用警示色，避免和常规操作长得一样。
class _MoreSheet extends StatelessWidget {
  const _MoreSheet({required this.container});

  final ContainerInfo container;

  @override
  Widget build(BuildContext context) {
    final running = container.running;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        container.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        container.statusText.isEmpty
                            ? container.status
                            : container.statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: running ? AppColors.okFill : AppColors.curtain,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    running ? '运行中' : '已停止',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: running ? AppColors.okInk : AppColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _MoreItem(
              icon: AppIcons.info,
              label: '详情',
              hint: '配置、挂载与端口',
              onTap: () => Navigator.of(context).pop('detail'),
            ),
            _MoreItem(
              icon: AppIcons.terminal,
              label: '查看日志',
              hint: '最近 200 行',
              onTap: () => Navigator.of(context).pop('logs'),
            ),
            _MoreItem(
              icon: AppIcons.terminal,
              label: '执行命令',
              hint: '容器内跑一条 sh 命令',
              onTap: () => Navigator.of(context).pop('exec'),
            ),
            _MoreItem(
              icon: running ? AppIcons.pause : AppIcons.play,
              label: running ? '暂停' : '恢复',
              hint: running ? '进程挂起，端口仍占用' : '让挂起的进程继续跑',
              onTap: () =>
                  Navigator.of(context).pop(running ? 'pause' : 'unpause'),
            ),
            _MoreItem(
              icon: AppIcons.refresh,
              label: '重建',
              hint: '按原配置换一个新实例',
              onTap: () => Navigator.of(context).pop('recreate'),
            ),
            const SizedBox(height: 4),
            Container(height: 1, color: AppColors.line),
            const SizedBox(height: 4),
            _MoreItem(
              icon: AppIcons.delete,
              label: '删除容器',
              hint: '删除后不能恢复',
              danger: true,
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreItem extends StatelessWidget {
  const _MoreItem({
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
    this.danger = false,
  });

  final AppIconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final ink = danger ? AppColors.dangerInk : AppColors.ink;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: danger ? AppColors.dangerFill : AppColors.canvas,
                borderRadius: BorderRadius.circular(10),
              ),
              child: AppIcon(icon, size: 17, color: ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
            const AppIcon(
              AppIcons.chevronRight,
              size: 16,
              color: AppColors.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}
