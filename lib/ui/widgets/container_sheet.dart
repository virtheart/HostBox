import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/providers.dart';
import '../../core/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_toast.dart';
import 'container_config_sheet.dart';
import 'skeletons.dart';

/// 容器详情抽屉：概况、日志，以及启停、重启、删除。
/// 数据来自 GET /containers/{id}，日志单独拉取，刷新不会闪。
class ContainerSheet extends ConsumerStatefulWidget {
  const ContainerSheet({
    super.key,
    required this.container,
    required this.onChanged,
  });

  final ContainerInfo container;

  /// 启停、删除之后通知列表刷新。
  final VoidCallback onChanged;

  @override
  ConsumerState<ContainerSheet> createState() => _ContainerSheetState();
}

class _ContainerSheetState extends ConsumerState<ContainerSheet> {
  Map<String, dynamic>? _detail;
  List<String> _logs = const [];
  String? _error;
  bool _loading = true;
  bool _logsLoading = false;
  bool _busy = false;
  bool _confirmDelete = false;
  bool _autoOpened = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  HostboxApi? get _api => ref.read(apiProvider);

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    try {
      final d = await api.containerDetail(widget.container.id);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _loading = false;
        _error = null;
      });
      // 截图用：HB_OPEN_CONFIG=env|binds 直接弹出配置面板（模拟器不能点）。
      const auto = String.fromEnvironment('HB_OPEN_CONFIG');
      if (auto.isNotEmpty && !_autoOpened) {
        _autoOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _editConfig(
            auto == 'binds'
                ? ContainerConfigKind.binds
                : ContainerConfigKind.env,
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _loadLogs() async {
    final api = _api;
    if (api == null) return;
    setState(() => _logsLoading = true);
    try {
      final lines = await api.containerLogs(widget.container.id, tail: 200);
      if (!mounted) return;
      setState(() => _logs = lines);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _logsLoading = false);
    }
  }

  Future<void> _action(String action) async {
    setState(() => _busy = true);
    try {
      await _api?.containerAction(widget.container.id, action);
      widget.onChanged();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 打开环境变量 / 挂载的编辑面板；保存后会自动重建，这里刷新详情就行。
  Future<void> _editConfig(ContainerConfigKind kind) async {
    final d = _detail;
    if (d == null) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ContainerConfigSheet(
        id: widget.container.id,
        name: '${d['name'] ?? widget.container.name}',
        kind: kind,
        env: [
          for (final e in (d['env'] as List? ?? const []))
            if (e is Map)
              {'key': '${e['key'] ?? ''}', 'value': '${e['value'] ?? ''}'},
        ],
        binds: [for (final b in (d['binds'] as List? ?? const [])) '$b'],
      ),
    );
    if (saved == true && mounted) {
      AppToast.show(context, '已保存并重建容器');
      widget.onChanged();
      await _load();
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await _api?.deleteContainer(widget.container.id);
      widget.onChanged();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _confirmDelete = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    final running = (d?['state'] ?? widget.container.state) == 'running';
    final name = '${d?['name'] ?? widget.container.name}';
    final statusText = '${d?['statusText'] ?? widget.container.statusText}';
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (ctx, controller) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusText.isEmpty
                            ? widget.container.state
                            : statusText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const AppIcon(AppIcons.close, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                if (_error != null) _ErrorLine(message: _error!),
                if (_loading && d == null) const SkeletonSheet(),
                if (d != null) ...[
                  _Metrics(detail: d),
                  const SizedBox(height: 14),
                  _InfoList(detail: d, container: widget.container),
                  const SizedBox(height: 12),
                  _ConfigBlock(
                    arrow: false,
                    title: '环境变量',
                    count: (d['env'] as List? ?? const []).length,
                    emptyText: '还没有设置环境变量',
                    onEdit: () => _editConfig(ContainerConfigKind.env),
                    lines: [
                      for (final e in (d['env'] as List? ?? const []))
                        if (e is Map)
                          ('${e['key'] ?? ''}', '${e['value'] ?? ''}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _ConfigBlock(
                    title: '挂载目录',
                    count: (d['mounts'] as List? ?? const []).length,
                    emptyText: '没有挂载目录',
                    onEdit: d['bindEditable'] == true
                        ? () => _editConfig(ContainerConfigKind.binds)
                        : null,
                    note: d['bindEditable'] == true
                        ? null
                        : '挂载由 compose 管理，改请走项目的 docker-compose',
                    lines: [
                      for (final m in (d['mounts'] as List? ?? const []))
                        if (m is Map)
                          ('${m['source'] ?? ''}', '${m['target'] ?? ''}'),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '最近日志',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _logsLoading ? null : _loadLogs,
                      child: Text(
                        _logsLoading
                            ? '读取中…'
                            : (_logs.isEmpty ? '查看日志' : '刷新日志'),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 260),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17171A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _logsLoading
                      ? const SkeletonLogLines(lines: 6)
                      : SingleChildScrollView(
                    child: Text(
                      _logs.isEmpty ? '还没有读取日志，点上面的「查看日志」' : _logs.join('\n'),
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: Color(0xFFD7D3CD),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_confirmDelete)
                  _ConfirmDelete(
                    busy: _busy,
                    onCancel: () => setState(() => _confirmDelete = false),
                    onConfirm: _remove,
                  )
                else
                  Row(
                    children: [
                      _SheetButton(
                        label: '删除',
                        onTap: _busy
                            ? null
                            : () => setState(() => _confirmDelete = true),
                      ),
                      const Spacer(),
                      if (running) ...[
                        _SheetButton(
                          label: '重启',
                          onTap: _busy ? null : () => _action('restart'),
                        ),
                        const SizedBox(width: 8),
                        _SheetButton(
                          label: '停止',
                          onTap: _busy ? null : () => _action('stop'),
                        ),
                      ] else
                        _SheetButton(
                          label: '启动',
                          accent: true,
                          onTap: _busy ? null : () => _action('start'),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.detail});

  final Map<String, dynamic> detail;

  @override
  Widget build(BuildContext context) {
    final cpu = (detail['cpu'] as num?)?.toDouble() ?? 0;
    final mem = (detail['memBytes'] as num?)?.toInt() ?? 0;
    final limit = (detail['memLimit'] as num?)?.toInt() ?? 0;
    final uptime = (detail['uptime'] as num?)?.toInt() ?? 0;
    String human(int bytes) {
      if (bytes <= 0) return '0 B';
      const units = ['B', 'KB', 'MB', 'GB', 'TB'];
      var value = bytes.toDouble();
      var i = 0;
      while (value >= 1024 && i < units.length - 1) {
        value /= 1024;
        i++;
      }
      return '${value.toStringAsFixed(i == 0 ? 0 : 1)} ${units[i]}';
    }

    String duration(int sec) {
      if (sec <= 0) return '—';
      final d = sec ~/ 86400;
      final h = (sec % 86400) ~/ 3600;
      final m = (sec % 3600) ~/ 60;
      if (d > 0) return d >= 7 ? '$d 天' : '$d 天 $h 小时';
      if (h > 0) return '$h 小时';
      return '$m 分钟';
    }

    return Row(
      children: [
        Expanded(
          child: _MetricTile(label: 'CPU', value: '${cpu.toStringAsFixed(1)}%'),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricTile(
            label: '内存',
            value: mem > 0 ? human(mem) : '—',
            hint: limit > 0 ? '上限 ${human(limit)}' : null,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricTile(label: '已运行', value: duration(uptime)),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value, this.hint});

  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          if (hint != null)
            Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppColors.inkFaint),
            ),
        ],
      ),
    );
  }
}

class _InfoList extends StatelessWidget {
  const _InfoList({required this.detail, required this.container});

  final Map<String, dynamic> detail;
  final ContainerInfo container;

  @override
  Widget build(BuildContext context) {
    final ports = (detail['ports'] as List? ?? const [])
        .whereType<Map>()
        .map((p) => '${p['public']}→${p['private']}/${p['type']}')
        .join('  ');
    final networks = (detail['networks'] as List? ?? const []).join('、');
    final restart = switch ('${detail['restart']}') {
      'always' => '总是重启',
      'unless-stopped' => '非手动停止时重启',
      'on-failure' => '失败时重启',
      _ => '不自动重启',
    };
    final rows = <(String, String)>[
      ('镜像', '${detail['image'] ?? container.image}'),
      if (ports.isNotEmpty) ('端口', ports),
      if ('${detail['command'] ?? ''}'.isNotEmpty)
        ('启动命令', '${detail['command']}'),
      ('重启策略', restart),
      if (networks.isNotEmpty) ('网络', networks),
      (
        '容器 ID',
        container.id.length > 12 ? container.id.substring(0, 12) : container.id,
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 68,
                    child: Text(
                      rows[i].$1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkFaint,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].$2,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 环境变量 / 挂载这类「配置详情」的展示卡：标题带条数，右上角是编辑入口，
/// 下面一行一条，左边键右边值，等宽数字方便纵向对齐比较。
class _ConfigBlock extends StatefulWidget {
  const _ConfigBlock({
    required this.title,
    required this.count,
    required this.emptyText,
    required this.lines,
    this.note,
    this.onEdit,
    this.arrow = true,
  });

  final String title;
  final int count;
  final String emptyText;
  final List<(String, String)> lines;
  final String? note;
  final VoidCallback? onEdit;

  /// 挂载用「源 → 目标」，环境变量是键值对，箭头反而多余。
  final bool arrow;

  @override
  State<_ConfigBlock> createState() => _ConfigBlockState();
}

class _ConfigBlockState extends State<_ConfigBlock> {
  // 变量可能有十几条，先露三条，剩下的展开看，别把详情页撑太长。
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final visible = _expanded ? lines : lines.take(3).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.glassSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${widget.title} · ${widget.count}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              if (widget.onEdit != null)
                GestureDetector(
                  onTap: widget.onEdit,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const AppIcon(
                          AppIcons.edit,
                          size: 12,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '编辑',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (lines.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                widget.emptyText,
                style: const TextStyle(fontSize: 12, color: AppColors.inkFaint),
              ),
            )
          else
            for (final line in visible)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        line.$1,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          fontFamily: 'monospace',
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                    if (widget.arrow)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '→',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Text(
                        line.$2.isEmpty ? '（空）' : line.$2,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          fontFamily: 'monospace',
                          fontFeatures: [FontFeature.tabularFigures()],
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          if (lines.length > 3)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        _expanded ? '收起' : '展开全部 ${lines.length} 条',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                      AppIcon(
                        _expanded ? AppIcons.expandLess : AppIcons.expandMore,
                        size: 13,
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (widget.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                widget.note!,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: AppColors.inkFaint,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ConfirmDelete extends StatelessWidget {
  const _ConfirmDelete({
    required this.busy,
    required this.onCancel,
    required this.onConfirm,
  });

  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '删除后不能恢复，确认删除这个容器？',
          style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SheetButton(label: '保留', onTap: busy ? null : onCancel),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SheetButton(
                label: busy ? '删除中…' : '确认删除',
                accent: true,
                onTap: busy ? null : onConfirm,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, this.onTap, this.accent = false});

  final String label;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: accent ? AppColors.accent : AppColors.glassSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: accent ? AppColors.accent : AppColors.line),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: accent ? AppColors.onAccent : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12, color: AppColors.dangerInk),
      ),
    );
  }
}
