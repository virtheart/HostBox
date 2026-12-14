import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/app_background.dart';
import '../widgets/app_toast.dart';
import '../widgets/container_exec_sheet.dart';
import '../widgets/skeletons.dart';
import '../theme/app_icons.dart';
import 'project_files_page.dart';

/// 项目画布：节点可拖动、画布可缩放平移，右上角部署、停止、保存。
///
/// 数据来自 `/projects/{id}`；拖完节点后点保存，坐标写回画布。
class ProjectPage extends ConsumerStatefulWidget {
  const ProjectPage({super.key, required this.id, required this.title});

  final int id;
  final String title;

  @override
  ConsumerState<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends ConsumerState<ProjectPage> {
  static const _nodeW = 132.0;
  static const _nodeH = 58.0;

  ProjectDetail? _detail;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _busy = false;
  Job? _job;
  bool _dirty = false;
  int _revision = 0;

  double _scale = 1;
  Offset _offset = Offset.zero;
  Size? _lastFitSize;
  Orientation? _layoutOrientation;
  Offset? _startFocal;
  Offset? _startOffset;
  double _startScale = 1;
  GraphNode? _dragNode;
  Offset? _dragStartWorld;

  /// 截图用：HB_OPEN_SERVICE=true 打开后自动点开第一个服务的动作面板。
  static const _autoService = bool.fromEnvironment('HB_OPEN_SERVICE');

  @override
  void initState() {
    super.initState();
    _load();
    if (_autoService) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 2500));
        final s = _detail?.services;
        if (mounted && s != null && s.isNotEmpty) await _showServiceActions(s.first);
      });
    }
  }

  HostboxApi? get _api => ref.read(apiProvider);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _api!.project(widget.id);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _dirty = false;
        _lastFitSize = null; // 数据变了，等 LayoutBuilder 按画布真实尺寸重新居中
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// 按设备方向把节点排成树：竖屏自上而下，横屏自左向右。
  ///
  /// 只在第一次打开、以及方向变化且画布没有未保存改动时调用，
  /// 用户手动拖过的位置不会被覆盖。
  void _autoLayout(ProjectDetail d, Orientation orientation) {
    if (d.nodes.isEmpty) return;
    final indegree = {for (final n in d.nodes) n.id: 0};
    final children = <String, List<String>>{};
    for (final e in d.edges) {
      if (!indegree.containsKey(e.source) || !indegree.containsKey(e.target)) {
        continue;
      }
      children.putIfAbsent(e.source, () => []).add(e.target);
      indegree[e.target] = indegree[e.target]! + 1;
    }
    final byId = {for (final n in d.nodes) n.id: n};
    final layer = {for (final n in d.nodes) n.id: 0};
    final queue = <GraphNode>[
      for (final n in d.nodes)
        if (indegree[n.id] == 0) n,
    ];
    final seen = <String>{};
    while (queue.isNotEmpty) {
      final n = queue.removeAt(0);
      if (!seen.add(n.id)) continue;
      for (final t in children[n.id] ?? const <String>[]) {
        final next = layer[n.id]! + 1;
        if (next > layer[t]!) layer[t] = next;
        indegree[t] = indegree[t]! - 1;
        if (indegree[t] == 0) queue.add(byId[t]!);
      }
    }
    final groups = <int, List<GraphNode>>{};
    for (final n in d.nodes) {
      groups.putIfAbsent(layer[n.id]!, () => []).add(n);
    }
    final layers = groups.keys.toList()..sort();
    for (final l in layers) {
      final list = groups[l]!..sort((a, b) => a.x.compareTo(b.x));
      for (var i = 0; i < list.length; i++) {
        final n = list[i];
        if (orientation == Orientation.portrait) {
          n.x = (i - (list.length - 1) / 2) * (_nodeW + 44);
          n.y = l * (_nodeH + 64);
        } else {
          n.x = l * (_nodeW + 64);
          n.y = (i - (list.length - 1) / 2) * (_nodeH + 44);
        }
      }
    }
  }

  /// 第一次打开（或画布尺寸变化）时把所有节点缩放平移到画布中间。
  void _fit(ProjectDetail d, Size size) {
    if (d.nodes.isEmpty) return;
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final n in d.nodes) {
      minX = math.min(minX, n.x - _nodeW / 2);
      maxX = math.max(maxX, n.x + _nodeW / 2);
      minY = math.min(minY, n.y - _nodeH / 2);
      maxY = math.max(maxY, n.y + _nodeH / 2);
    }
    const pad = 32.0;
    _scale = (math.min(
      size.width / (maxX - minX + pad * 2),
      size.height / (maxY - minY + pad * 2),
    )).clamp(0.45, 1.2);
    _offset = Offset(
      (size.width - (maxX - minX) * _scale) / 2 - minX * _scale,
      (size.height - (maxY - minY) * _scale) / 2 - minY * _scale,
    );
  }

  Future<void> _save() async {
    final d = _detail;
    if (d == null) return;
    setState(() => _saving = true);
    try {
      final saved = await _api!.saveGraph(widget.id, d.graphJson());
      if (!mounted) return;
      setState(() {
        _detail = saved;
        _dirty = false;
      });
      _toast('画布已保存');
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _runJob(Future<Job> Function() start) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _job = null;
    });
    try {
      var job = await start();
      if (!mounted) return;
      setState(() => _job = job);
      for (var i = 0; i < 120 && job.running; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        job = await _api!.job(job.id);
        if (!mounted) return;
        setState(() => _job = job);
      }
      await _load();
      if (!mounted) return;
      _toast(job.status == 'success' ? '操作完成' : (job.error ?? '操作失败'));
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _job = null;
        });
      }
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // 该页是独立 push 路由，不在 Scaffold 里：外层补一个 Material，
    // 否则 Text 会继承 MaterialApp 的兜底样式（红色双下划线）。
    return Material(
      type: MaterialType.transparency,
      child: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              Expanded(child: _body()),
              if (_job != null) _jobBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const AppIcon(AppIcons.back, color: AppColors.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (_detail != null)
                  Text(
                    '${_detail!.services.where((s) => s.running).length}/${_detail!.services.length} 个服务运行中',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: '项目文件',
            onPressed: _openFiles,
            icon: const AppIcon(
              AppIcons.folder,
              color: AppColors.ink,
              size: 21,
            ),
          ),
          IconButton(
            tooltip: '服务列表',
            onPressed: _detail == null ? null : _showServices,
            icon: const AppIcon(AppIcons.list, color: AppColors.ink, size: 21),
          ),
          // 画布没改动时不占位置：手机上这一行图标本来就很挤。
          if (_saving || _dirty)
            IconButton(
              tooltip: '保存画布',
              onPressed: !_dirty || _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const AppIcon(AppIcons.save, color: AppColors.accent),
            ),
          IconButton(
            tooltip: '停止项目',
            onPressed: _busy
                ? null
                : () => _runJob(() => _api!.stop(widget.id)),
            icon: const AppIcon(
              AppIcons.stopCircle,
              color: AppColors.ink,
              size: 22,
            ),
          ),
          IconButton(
            tooltip: '部署项目',
            onPressed: _busy
                ? null
                : () => _runJob(() => _api!.deploy(widget.id)),
            icon: const AppIcon(
              AppIcons.rocket,
              color: AppColors.accent,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const SingleChildScrollView(child: SkeletonCanvas());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: _load, child: const Text('重试')),
            ],
          ),
        ),
      );
    }
    final d = _detail;
    if (d == null || d.nodes.isEmpty) {
      return const Center(
        child: Text(
          '画布还是空的，先在网页版里把服务摆好',
          style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final orientation = MediaQuery.orientationOf(context);
        if (_layoutOrientation != orientation && !_dirty) {
          _layoutOrientation = orientation;
          _autoLayout(d, orientation);
          _lastFitSize = null;
        }
        if (_lastFitSize != size) {
          _lastFitSize = size;
          _fit(d, size);
        }
        return GestureDetector(
          onTapUp: (details) => _onTap(details.localPosition),
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: (_) => _dragNode = null,
          child: CustomPaint(
            painter: _GraphPainter(
              detail: d,
              nodeSize: const Size(_nodeW, _nodeH),
              offset: _offset,
              scale: _scale,
              revision: _revision,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }

  void _onTap(Offset local) {
    final d = _detail;
    if (d == null) return;
    final world = (local - _offset) / _scale;
    for (final n in d.nodes) {
      final rect = Rect.fromCenter(
        center: Offset(n.x, n.y),
        width: _nodeW,
        height: _nodeH,
      );
      if (rect.contains(world)) {
        _showNode(n);
        return;
      }
    }
  }

  void _onScaleStart(ScaleStartDetails d) {
    _startFocal = d.focalPoint;
    _startOffset = _offset;
    _startScale = _scale;
    _dragStartWorld = (d.localFocalPoint - _offset) / _scale;
    _dragNode = null;
    final detail = _detail;
    if (detail != null) {
      for (final n in detail.nodes) {
        final rect = Rect.fromCenter(
          center: Offset(n.x, n.y),
          width: _nodeW,
          height: _nodeH,
        );
        if (rect.contains(_dragStartWorld!)) {
          _dragNode = n;
          break;
        }
      }
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount == 1 && _dragNode != null && _dragStartWorld != null) {
      final world = (d.localFocalPoint - _offset) / _scale;
      final delta = world - _dragStartWorld!;
      setState(() {
        _dragNode!.x += delta.dx;
        _dragNode!.y += delta.dy;
        _dirty = true;
        _revision++;
        _dragStartWorld = world;
      });
      return;
    }
    if (d.pointerCount == 1) {
      setState(() => _offset = _startOffset! + (d.focalPoint - _startFocal!));
      return;
    }
    final scale = (_startScale * d.scale).clamp(0.35, 2.5);
    final focalWorld = (_startFocal! - _startOffset!) / _startScale;
    setState(() {
      _scale = scale;
      _offset = d.focalPoint - focalWorld * scale;
    });
  }

  void _showNode(GraphNode node) {
    final services =
        _detail?.services.where((s) => s.name == node.data.name).toList() ??
        const <ServiceState>[];
    final service = services.isEmpty ? null : services.first;
    final domain = _detail?.domains
        .where((d) => d.host == node.data.name)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TypeIcon(type: node.type),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    node.data.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (service != null) _StatePill(state: service.state),
              ],
            ),
            const SizedBox(height: 12),
            if (node.data.image.isNotEmpty) _kv('镜像', node.data.image),
            if (node.type == 'domain' && domain != null && domain.isNotEmpty)
              _kv('证书', '剩余 ${domain.first.expiresInDays} 天'),
            if (service != null)
              _kv(
                '状态',
                service.statusText.isNotEmpty
                    ? service.statusText
                    : (service.status.isEmpty ? service.state : service.status),
              ),
            const SizedBox(height: 14),
            if (service != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showLogs(service.name),
                  icon: const AppIcon(AppIcons.receipt, size: 18),
                  label: const Text('查看日志'),
                ),
              ),
            if (node.type == 'domain' && domain != null && domain.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _toast('在浏览器里打开 ${domain.first.url}'),
                  icon: const AppIcon(AppIcons.external, size: 18),
                  label: const Text('打开域名'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openFiles() {
    final d = _detail;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectFilesPage(
          projectId: widget.id,
          projectName: d?.name ?? widget.title,
          projectTitle: widget.title,
        ),
      ),
    );
  }

  void _showServices() {
    final services = _detail?.services ?? const <ServiceState>[];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '服务',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            for (final s in services)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  s.name,
                  style: const TextStyle(fontSize: 13, color: AppColors.ink),
                ),
                subtitle: Text(
                  s.image.isEmpty ? s.type : s.image,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkMuted,
                  ),
                ),
                trailing: _StatePill(state: s.state),
                onTap: () {
                  Navigator.of(context).pop();
                  _showServiceActions(s);
                },
              ),
            if (services.isEmpty)
              const Text(
                '还没有服务，先在网页版画布上加节点',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
          ],
        ),
      ),
    );
  }

  /// 点服务进来：日志、在容器里执行命令、看数据库密码，手机上都能直接处理。
  Future<void> _showServiceActions(ServiceState s) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    s.image.isEmpty
                        ? s.type
                        : '${s.image} · ${s.type == 'db' ? '数据库' : '应用'}',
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
            const SizedBox(height: 6),
            _ServiceAction(
              icon: AppIcons.list,
              label: '查看日志',
              hint: '最近 200 行，支持下拉刷新',
              onTap: () => Navigator.of(ctx).pop('logs'),
            ),
            _ServiceAction(
              icon: AppIcons.terminal,
              label: '执行命令',
              hint: '在这个服务的容器里跑一条命令',
              onTap: () => Navigator.of(ctx).pop('exec'),
            ),
            if (s.type == 'db')
              _ServiceAction(
                icon: AppIcons.keyOff,
                label: '查看数据库密码',
                hint: '存在项目的 .env 里，可复制',
                onTap: () => Navigator.of(ctx).pop('password'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'logs':
        await _showLogs(s.name);
      case 'exec':
        await _openExec(s.name);
      case 'password':
        await _showPassword(s.name);
    }
  }

  Future<void> _openExec(String service) async {
    final d = _detail;
    if (d == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ContainerExecSheet(
        id: '',
        name: widget.title,
        projectId: widget.id,
        services: [for (final s in d.services) s.name],
        service: service,
      ),
    );
  }

  Future<void> _showPassword(String service) async {
    String password;
    try {
      password = await _api!.projectPassword(widget.id, service);
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$service 的密码',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '只存在项目目录的 .env 里，改密码请改完重新部署',
                style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFF17171A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SelectableText(
                  password.isEmpty ? '（还没有生成）' : password,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.6,
                    fontFamily: 'monospace',
                    color: Color(0xFFD7D3CD),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: password));
                  if (ctx.mounted) AppToast.show(ctx, '密码已复制');
                },
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.line),
                    color: AppColors.glassSoft,
                  ),
                  child: const Text(
                    '复制密码',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLogs(String service) async {
    try {
      final lines = await _api!.logs(widget.id, service);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
          height: MediaQuery.of(context).size.height * 0.72,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1B18),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '$service 日志',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const AppIcon(
                      AppIcons.close,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          line,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFE6E0D6),
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      _toast('$e');
    }
  }

  Widget _jobBar() {
    final job = _job!;
    final last = job.lines.isEmpty ? (job.error ?? '') : job.lines.last;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x8CFFFFFF)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: job.running
                ? const CircularProgressIndicator(strokeWidth: 1.6)
                : AppIcon(
                    job.status == 'success'
                        ? AppIcons.checkCircle
                        : AppIcons.errorFill,
                    size: 15,
                    color: job.status == 'success'
                        ? AppColors.okInk
                        : AppColors.dangerInk,
                  ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              last.isEmpty ? '任务进行中…' : last,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: Text(
              key,
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11.5, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({required this.state});

  final String state;

  @override
  Widget build(BuildContext context) {
    final (fill, ink, label) = switch (state) {
      'running' => (AppColors.okFill, AppColors.okInk, '运行中'),
      'exited' => (AppColors.dangerFill, AppColors.dangerInk, '已停止'),
      'created' => (AppColors.infoFill, AppColors.infoInk, '已创建'),
      _ => (AppColors.glassSoft, AppColors.inkMuted, '未部署'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
    );
  }
}

class _TypeIcon extends StatelessWidget {
  const _TypeIcon({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (type) {
      'domain' => (AppIcons.globe, AppColors.infoInk),
      'database' => (AppIcons.database, AppColors.warnInk),
      'storage' => (AppIcons.folder, AppColors.warnInk),
      _ => (AppIcons.server, AppColors.accent),
    };
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: AppIcon(icon, size: 18, color: color),
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.detail,
    required this.nodeSize,
    required this.offset,
    required this.scale,
    required this.revision,
  });

  final ProjectDetail detail;
  final Size nodeSize;
  final Offset offset;
  final double scale;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale, scale);
    final byId = {for (final n in detail.nodes) n.id: n};
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x665E564C);
    for (final e in detail.edges) {
      final a = byId[e.source];
      final b = byId[e.target];
      if (a == null || b == null) continue;
      final start = Offset(a.x, a.y);
      final end = Offset(b.x, b.y);
      final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(mid.dx, start.dy, mid.dx, end.dy, end.dx, end.dy);
      canvas.drawPath(path, line);
      // 箭头
      final angle = math.atan2(end.dy - mid.dy, end.dx - mid.dx);
      const arrow = 7.0;
      final arrowPath = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(
          end.dx - arrow * math.cos(angle - 0.45),
          end.dy - arrow * math.sin(angle - 0.45),
        )
        ..lineTo(
          end.dx - arrow * math.cos(angle + 0.45),
          end.dy - arrow * math.sin(angle + 0.45),
        )
        ..close();
      canvas.drawPath(arrowPath, line..style = PaintingStyle.fill);
      line.style = PaintingStyle.stroke;
    }

    for (final n in detail.nodes) {
      final rect = Rect.fromCenter(
        center: Offset(n.x, n.y),
        width: nodeSize.width,
        height: nodeSize.height,
      );
      final r = RRect.fromRectAndRadius(rect, const Radius.circular(16));
      canvas.drawRRect(
        r.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x1A000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawRRect(r, Paint()..color = Colors.white);
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0x332B241B),
      );
      final (icon, color) = switch (n.type) {
        'domain' => (AppIcons.globe, AppColors.infoInk),
        'database' => (AppIcons.database, AppColors.warnInk),
        'storage' => (AppIcons.folder, AppColors.warnInk),
        _ => (AppIcons.server, AppColors.accent),
      };
      final iconRect = Rect.fromCircle(
        center: Offset(rect.left + 26, rect.center.dy),
        radius: 14,
      );
      canvas.drawCircle(
        iconRect.center,
        14,
        Paint()..color = color.withValues(alpha: 0.14),
      );
      _drawIcon(canvas, icon, iconRect.center, color, 15);
      final name = n.data.name;
      final painter = TextPainter(
        text: TextSpan(
          text: name,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: nodeSize.width - 66);
      painter.paint(
        canvas,
        Offset(rect.left + 46, rect.center.dy - painter.height / 2),
      );
      final state = detail.services.where((s) => s.name == name).toList();
      if (state.isNotEmpty) {
        final color2 = state.first.running
            ? AppColors.okInk
            : (state.first.state == 'exited'
                  ? AppColors.dangerInk
                  : AppColors.inkFaint);
        canvas.drawCircle(
          Offset(rect.right - 12, rect.top + 12),
          4,
          Paint()..color = color2,
        );
      }
    }
    canvas.restore();
  }

  void _drawIcon(
    Canvas canvas,
    AppIconData icon,
    Offset center,
    Color color,
    double size,
  ) {
    paintAppIcon(canvas, icon, center, color, size);
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) =>
      oldDelegate.detail != detail ||
      oldDelegate.nodeSize != nodeSize ||
      oldDelegate.offset != offset ||
      oldDelegate.scale != scale ||
      oldDelegate.revision != revision;
}

/// 服务动作面板里的一行：图标 + 标题 + 一句说明。
class _ServiceAction extends StatelessWidget {
  const _ServiceAction({
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        child: Row(
          children: [
            AppIcon(icon, size: 18, color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const AppIcon(AppIcons.chevronRight, size: 13, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }
}
