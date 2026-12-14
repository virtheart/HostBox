import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/container_sheet.dart';
import '../widgets/page_scaffold.dart';

/// 容器：列出服务器上的容器，查看状态、端口，并支持启停重启。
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
    setState(() => _busyId = c.id);
    try {
      await ref.read(apiProvider)!.containerAction(c.id, action);
      if (!mounted) return;
      _toast('${c.name}：$action 已执行');
      await _load();
    } catch (e) {
      if (mounted) _toast('$e');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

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
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            selectedBackgroundColor: AppColors.accent,
            selectedForegroundColor: Colors.white,
          ),
          segments: const [
            ButtonSegment(value: true, label: Text('全部')),
            ButtonSegment(value: false, label: Text('运行中')),
          ],
          selected: {_all},
          onSelectionChanged: (set) {
            setState(() => _all = set.first);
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
                onAction: (action) => _action(_items[i], action),
                onTap: () => _openDetail(_items[i]),
              ),
              if (i != _items.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _ContainerCard extends StatelessWidget {
  const _ContainerCard({
    required this.item,
    required this.stat,
    required this.busy,
    required this.onAction,
    required this.onTap,
  });

  final ContainerInfo item;

  /// 实时占用，后端暂时拿不到时为 null。
  final ContainerStat? stat;
  final bool busy;
  final VoidCallback onTap;
  final ValueChanged<String> onAction;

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
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x7AFFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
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
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              item.image,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
            ),
            if (stat != null) ...[
              const SizedBox(height: 4),
              Text(
                'CPU ${formatPercent(stat!.cpu)} · 内存 ${formatBytes(stat!.mem)} · ↑ ${formatRate(stat!.netTx)} ↓ ${formatRate(stat!.netRx)}',
                style: const TextStyle(fontSize: 10, color: AppColors.inkMuted),
              ),
            ],
            if (item.ip.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                item.ip,
                style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
              ),
            ],
            if (item.ports.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.ports.map((p) => p.text).join('  '),
                style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
              ),
            ],
            if (item.statusText.isNotEmpty || item.status.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.statusText.isNotEmpty ? item.statusText : item.status,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (item.running) ...[
                  _MiniButton(
                    label: '停止',
                    busy: busy,
                    onTap: () => onAction('stop'),
                  ),
                  const SizedBox(width: 8),
                  _MiniButton(
                    label: '重启',
                    busy: busy,
                    onTap: () => onAction('restart'),
                  ),
                ] else
                  _MiniButton(
                    label: '启动',
                    busy: busy,
                    accent: true,
                    onTap: () => onAction('start'),
                  ),
                const Spacer(),
                Text(
                  item.id.length > 12 ? item.id.substring(0, 12) : item.id,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.inkFaint,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.label,
    required this.onTap,
    this.busy = false,
    this.accent = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool busy;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: OutlinedButton(
        onPressed: busy ? null : onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: accent ? AppColors.accent : AppColors.ink,
          side: BorderSide(color: accent ? AppColors.accent : AppColors.line),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: busy
            ? const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 1.6),
              )
            : Text(label, style: const TextStyle(fontSize: 10.5)),
      ),
    );
  }
}
