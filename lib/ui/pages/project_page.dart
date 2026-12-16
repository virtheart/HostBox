import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/project_graph_ops.dart';
import '../../core/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../widgets/app_background.dart';
import '../widgets/app_bottom_bar.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_toast.dart';
import '../widgets/container_exec_sheet.dart';
import '../widgets/project_canvas_sheets.dart';
import '../widgets/skeletons.dart';
import 'app_store_page.dart';
import 'project_files_page.dart';

/// 项目详情与可视画布：支持双击/长按/工具栏添加节点、可视化连线、
/// 单节点容器启停与完整配置、撤销重做、YAML 编辑、历史回滚与应用商店备份升级。
class ProjectPage extends ConsumerStatefulWidget {
  const ProjectPage({
    super.key,
    required this.id,
    required this.title,
    this.initialJob,
  });

  final int id;
  final String title;
  final Job? initialJob;

  @override
  ConsumerState<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends ConsumerState<ProjectPage> {
  static const _nodeW = 156.0;
  static const _nodeH = 66.0;

  ProjectDetail? _detail;
  StoreUpdateInfo? _storeUpdate;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _busy = false;
  Job? _job;
  final ValueNotifier<Job?> _jobNotifier = ValueNotifier<Job?>(null);
  int _pollSeq = 0;

  bool _dirty = false;
  GraphSnapshot? _savedSnapshot;
  int _revision = 0;
  String _viewMode = 'canvas'; // 'canvas' | 'list'
  String? _selectedNodeId;
  bool _connectMode = false;
  String? _connectSourceId;
  bool _disconnectMode = false;
  GraphNode? _wireSourceNode;
  Offset? _wireStartLocal;
  Offset? _wireEndWorld;
  String? _wireHoverTargetId;
  final List<GraphSnapshot> _undoStack = [];
  final List<GraphSnapshot> _redoStack = [];

  double _scale = 1;
  Offset _offset = Offset.zero;
  Size? _lastFitSize;
  Size? _canvasSize;
  Orientation? _layoutOrientation;
  Offset? _startFocal;
  Offset? _startOffset;
  double _startScale = 1;
  GraphNode? _dragNode;
  Offset? _dragStartWorld;
  bool _dragRecorded = false;
  Offset? _lastDoubleTapLocal;

  static const _autoService = bool.fromEnvironment('HB_OPEN_SERVICE');

  @override
  void initState() {
    super.initState();
    final initJob = widget.initialJob;
    if (initJob != null) {
      _job = initJob;
      _jobNotifier.value = initJob;
      _busy = initJob.running;
      if (initJob.running) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _pollJob(initJob);
        });
      }
    }
    _load();
    if (_autoService) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 2500));
        final s = _detail?.services;
        if (mounted && s != null && s.isNotEmpty) {
          await _showServiceActions(s.first);
        }
      });
    }
  }

  @override
  void dispose() {
    _pollSeq++;
    _jobNotifier.dispose();
    super.dispose();
  }

  HostboxApi? get _api => ref.read(apiProvider);

  Future<void> _load({bool preserveGraph = false}) async {
    if (!preserveGraph) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await _api!.project(widget.id);
      if (!mounted) return;
      setState(() {
        if (preserveGraph && _dirty && _detail != null) {
          _detail = ProjectDetail(
            id: d.id,
            name: d.name,
            title: d.title,
            phase: d.phase,
            statusText: d.statusText,
            statusReason: d.statusReason,
            nodes: _detail!.nodes,
            edges: _detail!.edges,
            services: d.services,
            compose: d.compose,
            domains: d.domains,
            job: d.job,
            store: d.store,
          );
        } else {
          _detail = d;
          _dirty = false;
          _savedSnapshot = GraphSnapshot.capture(d.nodes, d.edges);
          _lastFitSize = null;
        }
        _loading = false;
        _error = null;
      });
      if (d.store != null) {
        unawaited(_loadStoreUpdate());
      }
      final activeJob = d.job;
      if (activeJob != null &&
          activeJob.running &&
          (_job?.id != activeJob.id || !_busy)) {
        _pollJob(activeJob);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _loadStoreUpdate() async {
    final api = _api;
    if (api == null) return;
    try {
      final upd = await api.projectStoreUpdate(widget.id);
      if (!mounted) return;
      setState(() => _storeUpdate = upd);
    } catch (_) {
      // 检查商店更新失败不打扰正常画布使用
    }
  }

  void _recordUndo() {
    final d = _detail;
    if (d == null) return;
    _undoStack.add(GraphSnapshot.capture(d.nodes, d.edges));
    if (_undoStack.length > 50) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _undo() {
    final d = _detail;
    if (d == null || _undoStack.isEmpty) return;
    _redoStack.add(GraphSnapshot.capture(d.nodes, d.edges));
    final prev = _undoStack.removeLast();
    setState(() {
      d.nodes
        ..clear()
        ..addAll(prev.cloneNodes());
      d.edges
        ..clear()
        ..addAll(prev.cloneEdges());
      _dirty = !(_savedSnapshot?.sameAs(d.nodes, d.edges) ?? false);
      _revision++;
    });
  }

  void _redo() {
    final d = _detail;
    if (d == null || _redoStack.isEmpty) return;
    _undoStack.add(GraphSnapshot.capture(d.nodes, d.edges));
    final next = _redoStack.removeLast();
    setState(() {
      d.nodes
        ..clear()
        ..addAll(next.cloneNodes());
      d.edges
        ..clear()
        ..addAll(next.cloneEdges());
      _dirty = !(_savedSnapshot?.sameAs(d.nodes, d.edges) ?? false);
      _revision++;
    });
  }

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

  void _fit(ProjectDetail d, Size size) {
    if (d.nodes.isEmpty) {
      _scale = 1;
      _offset = Offset(size.width / 2, size.height / 2);
      return;
    }
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final n in d.nodes) {
      minX = math.min(minX, n.x - _nodeW / 2);
      maxX = math.max(maxX, n.x + _nodeW / 2);
      minY = math.min(minY, n.y - _nodeH / 2);
      maxY = math.max(maxY, n.y + _nodeH / 2);
    }
    const pad = 36.0;
    _scale = (math.min(
      size.width / (maxX - minX + pad * 2),
      size.height / (maxY - minY + pad * 2),
    )).clamp(0.42, 1.15);
    _offset = Offset(
      (size.width - (maxX - minX) * _scale) / 2 - minX * _scale,
      (size.height - (maxY - minY) * _scale) / 2 - minY * _scale,
    );
  }

  Future<bool> _save({bool quiet = false}) async {
    final d = _detail;
    if (d == null) return false;
    final issue = validateDomainNodes(d.nodes, d.edges);
    if (issue != null) {
      _toast(issue);
      return false;
    }
    setState(() => _saving = true);
    try {
      final saved = await _api!.saveGraph(widget.id, d.graphJson());
      if (!mounted) return false;
      setState(() {
        _detail = saved;
        _dirty = false;
        _savedSnapshot = GraphSnapshot.capture(saved.nodes, saved.edges);
        _revision++;
      });
      if (!quiet) _toast('画布已保存');
      return true;
    } catch (e) {
      if (mounted) _toast('$e');
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deployWithAutoSave() async {
    if (_dirty) {
      final ok = await _save(quiet: true);
      if (!ok || !mounted) return;
    }
    await _runJob(() => _api!.deploy(widget.id));
  }

  Future<void> _pollJob(Job startJob) async {
    final seq = ++_pollSeq;
    var job = startJob;
    if (!mounted) return;
    setState(() {
      _busy = job.running;
      _job = job;
      _jobNotifier.value = job;
    });
    try {
      for (
        var i = 0;
        i < 600 && job.running && mounted && seq == _pollSeq;
        i++
      ) {
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!mounted || seq != _pollSeq) return;
        try {
          job = await _api!.job(job.id);
        } catch (_) {
          continue;
        }
        if (!mounted || seq != _pollSeq) return;
        setState(() {
          _job = job;
          _jobNotifier.value = job;
        });
      }
      if (!mounted || seq != _pollSeq) return;
      await _load();
      if (!mounted || seq != _pollSeq) return;
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      unawaited(ref.read(overviewProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      _toast(
        job.succeeded
            ? '${job.kindLabel}完成'
            : (job.error ?? '${job.kindLabel}失败'),
      );
    } finally {
      if (mounted && seq == _pollSeq) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _runJob(Future<Job> Function() start) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final job = await start();
      if (!mounted) return;
      await _pollJob(job);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _toast('$e');
      }
    }
  }

  Future<void> _addNodeAt(Offset worldPos) async {
    final d = _detail;
    if (d == null) return;
    final picked = await showModalBottomSheet<({String type, String engine})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const AddNodeSheet(),
    );
    if (picked == null || !mounted) return;

    final node = createCanvasNode(
      type: picked.type,
      engine: picked.engine,
      existing: d.nodes,
      x: worldPos.dx,
      y: worldPos.dy,
    );
    _recordUndo();
    setState(() {
      d.nodes.add(node);
      _selectedNodeId = node.id;
      _dirty = true;
      _revision++;
    });
    await _openNodeInspector(node);
  }

  Offset _canvasCenterWorld() {
    final size = _canvasSize ?? MediaQuery.sizeOf(context);
    final centerLocal = Offset(size.width / 2, size.height / 2);
    final base = (centerLocal - _offset) / _scale;
    final n = _detail?.nodes.length ?? 0;
    return base + Offset((n % 3) * 26.0, (n % 3) * 22.0);
  }

  bool get _isVertical =>
      (_layoutOrientation ?? MediaQuery.orientationOf(context)) ==
      Orientation.portrait;

  void _openConnectMode({String? sourceId}) {
    final d = _detail;
    if (d == null) return;
    if (d.nodes.length < 2) {
      _toast('画布至少需要两个节点才能连线，可直接拖动节点上的「+」添加关联节点');
      return;
    }
    if (sourceId != null) {
      final src = d.nodes.where((n) => n.id == sourceId).firstOrNull;
      if (src != null && normalizeNodeKind(src.type) == 'volume') {
        _toast('存储节点只能作为被挂载目标，请从应用或数据库节点发起连线');
        return;
      }
    }
    setState(() {
      _disconnectMode = false;
      _connectMode = true;
      _connectSourceId = sourceId;
      _selectedNodeId = sourceId;
      _revision++;
    });
  }

  void _completeConnect(String targetId) {
    final srcId = _connectSourceId;
    if (srcId == null) return;
    _connectSmart(srcId, targetId);
  }

  bool _connectSmart(String firstId, String secondId) {
    final d = _detail;
    if (d == null) return false;
    final res = connectCanvasNodesSmart(
      nodes: d.nodes,
      edges: d.edges,
      firstId: firstId,
      secondId: secondId,
    );
    if (res.error != null) {
      _toast(res.error!);
      return false;
    }
    final edge = res.edge!;
    _recordUndo();
    setState(() {
      d.edges.add(edge);
      if (res.autoDomainPort != null) {
        final src = d.nodes.where((n) => n.id == edge.source).firstOrNull;
        if (src != null) {
          src.data = src.data.copyWith(port: res.autoDomainPort);
        }
      }
      _connectMode = false;
      _connectSourceId = null;
      _dirty = true;
      _revision++;
    });
    unawaited(HapticFeedback.mediumImpact());
    _toast('已连接节点，记得点右上角「保存」生效');
    return true;
  }

  void _removeEdgeImmediate(GraphEdge edge) {
    final d = _detail;
    if (d == null) return;
    _recordUndo();
    setState(() {
      d.edges.removeWhere((e) => e.id == edge.id);
      if (_disconnectMode) {
        final hasMore = d.edges.any(
          (e) =>
              _selectedNodeId == null ||
              e.source == _selectedNodeId ||
              e.target == _selectedNodeId,
        );
        if (!hasMore) _disconnectMode = false;
      }
      _dirty = true;
      _revision++;
    });
    unawaited(HapticFeedback.lightImpact());
    _toast('已断开连线，可点「撤销」恢复');
  }

  void _deleteNodeImmediate(GraphNode node) {
    final d = _detail;
    if (d == null) return;
    _recordUndo();
    setState(() {
      d.edges.removeWhere((e) => e.source == node.id || e.target == node.id);
      d.nodes.removeWhere((n) => n.id == node.id);
      if (_selectedNodeId == node.id) _selectedNodeId = null;
      if (_connectSourceId == node.id) {
        _connectSourceId = null;
        _connectMode = false;
      }
      _disconnectMode = false;
      _dirty = true;
      _revision++;
    });
    unawaited(HapticFeedback.mediumImpact());
    _toast('已移除节点，可点「撤销」恢复');
  }

  void _duplicateNode(GraphNode node) {
    final d = _detail;
    if (d == null) return;
    final kind = normalizeNodeKind(node.type);
    final newName = kind == 'domain'
        ? ''
        : uniqueNodeName(d.nodes, node.data.name);
    final copy = GraphNode(
      id: randomGraphId('n'),
      type: node.type,
      x: node.x + (_isVertical ? 36 : 24),
      y: node.y + (_isVertical ? 24 : 84),
      data: node.data.copyWith(name: newName),
    );
    _recordUndo();
    setState(() {
      d.nodes.add(copy);
      _selectedNodeId = copy.id;
      _dirty = true;
      _revision++;
    });
    _toast('已复制节点，可拖动或点击编辑');
  }

  Offset _defaultDownstreamOffset(GraphNode src) {
    final d = _detail;
    final base = _isVertical
        ? Offset(src.x, src.y + _nodeH + 64)
        : Offset(src.x + _nodeW + 64, src.y);
    if (d == null) return base;
    var candidate = base;
    for (var i = 0; i < 6; i++) {
      final clash = d.nodes.any(
        (n) => (Offset(n.x, n.y) - candidate).distance < 52,
      );
      if (!clash) break;
      candidate += _isVertical ? const Offset(48, 0) : const Offset(0, 48);
    }
    return candidate;
  }

  Future<void> _openDownstreamPicker(
    GraphNode source,
    Offset targetWorld, {
    bool keepPreviewWire = false,
  }) async {
    final d = _detail;
    if (d == null) return;
    if (keepPreviewWire) {
      setState(() {
        _wireSourceNode = source;
        _wireEndWorld = targetWorld;
        _wireHoverTargetId = null;
        _revision++;
      });
    }
    try {
      final picked =
          await showModalBottomSheet<
            ({
              GraphNode? existingTarget,
              String? createType,
              String? createEngine,
            })
          >(
            context: context,
            isScrollControlled: true,
            backgroundColor: AppColors.surface,
            barrierColor: AppColors.ink.withValues(alpha: 0.45),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            builder: (_) => DownstreamConnectSheet(
              source: source,
              existingNodes: d.nodes,
              edges: d.edges,
            ),
          );
      if (!mounted || picked == null) return;
      if (picked.existingTarget != null) {
        _connectSmart(source.id, picked.existingTarget!.id);
        return;
      }
      final createType = picked.createType;
      if (createType == null) return;

      final pos = _isVertical && createType == 'domain'
          ? Offset(source.x, source.y - _nodeH - 64)
          : (!(_isVertical) && createType == 'domain'
                ? Offset(source.x - _nodeW - 64, source.y)
                : targetWorld);
      final created = createCanvasNode(
        type: createType,
        engine: picked.createEngine ?? '',
        existing: d.nodes,
        x: pos.dx,
        y: pos.dy,
      );
      final tempNodes = [...d.nodes, created];
      final res = connectCanvasNodesSmart(
        nodes: tempNodes,
        edges: d.edges,
        firstId: source.id,
        secondId: created.id,
      );
      _recordUndo();
      setState(() {
        d.nodes.add(created);
        if (res.edge != null) {
          d.edges.add(res.edge!);
          if (res.autoDomainPort != null && res.edge!.source == created.id) {
            created.data = created.data.copyWith(port: res.autoDomainPort);
          }
        }
        _selectedNodeId = created.id;
        _dirty = true;
        _revision++;
      });
      await _openNodeInspector(created);
    } finally {
      if (mounted && _wireSourceNode != null) {
        setState(() {
          _wireSourceNode = null;
          _wireStartLocal = null;
          _wireEndWorld = null;
          _wireHoverTargetId = null;
          _revision++;
        });
      }
    }
  }

  Future<void> _confirmRemoveEdge(GraphEdge edge) async {
    final d = _detail;
    if (d == null) return;
    final byId = {for (final n in d.nodes) n.id: n};
    final srcName = byId[edge.source]?.data.name ?? edge.source;
    final dstName = byId[edge.target]?.data.name ?? edge.target;
    final ok = await showAppConfirmDialog(
      context,
      title: '删除这条连线？',
      message: '确定断开「$srcName → $dstName」之间的连接吗？',
      confirmLabel: '断开连线',
      icon: AppIcons.linkOff,
      tone: AppDialogTone.danger,
    );
    if (ok != true || !mounted) return;
    _recordUndo();
    setState(() {
      d.edges.removeWhere((e) => e.id == edge.id);
      _dirty = true;
      _revision++;
    });
    _toast('已断开连线');
  }

  Future<void> _openNodeInspector(GraphNode node) async {
    final d = _detail;
    final api = _api;
    if (d == null || api == null) return;
    setState(() {
      _selectedNodeId = node.id;
      _revision++;
    });

    final res = await showModalBottomSheet<NodeInspectorResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => NodeInspectorSheet(
        node: node,
        allNodes: d.nodes,
        edges: d.edges,
        services: d.services,
        domains: d.domains,
        projectId: widget.id,
        api: api,
      ),
    );
    if (!mounted || res == null) return;

    if (res.containerChanged) {
      await _load(preserveGraph: true);
      if (!mounted) return;
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      unawaited(ref.read(overviewProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
    }

    if (res.deleted) {
      _recordUndo();
      setState(() {
        d.edges.removeWhere((e) => e.source == node.id || e.target == node.id);
        d.nodes.removeWhere((n) => n.id == node.id);
        if (_selectedNodeId == node.id) _selectedNodeId = null;
        _dirty = true;
        _revision++;
      });
      _toast('已移除节点');
      return;
    }

    var changed = false;
    if (res.updatedData != null ||
        res.removedEdgeIds.isNotEmpty ||
        (normalizeNodeKind(node.type) == 'domain' &&
            res.retargetAppId != null)) {
      _recordUndo();
      setState(() {
        if (res.updatedData != null) {
          node.data = res.updatedData!;
          changed = true;
        }
        if (res.removedEdgeIds.isNotEmpty) {
          d.edges.removeWhere((e) => res.removedEdgeIds.contains(e.id));
          changed = true;
        }
        if (normalizeNodeKind(node.type) == 'domain' &&
            res.retargetAppId != null &&
            res.retargetAppId!.isNotEmpty) {
          final currentTarget = d.edges
              .where((e) => e.source == node.id)
              .firstOrNull
              ?.target;
          if (currentTarget != res.retargetAppId) {
            d.edges.removeWhere((e) => e.source == node.id);
            d.edges.add(
              GraphEdge(
                id: randomGraphId('e'),
                source: node.id,
                target: res.retargetAppId!,
              ),
            );
            changed = true;
          }
        }
        if (changed) {
          _dirty = true;
          _revision++;
        }
      });
    }

    if (res.startConnect) {
      _openConnectMode(sourceId: node.id);
    } else if (res.openLogs) {
      await _showLogs(node.data.name);
    } else if (res.openTerminal) {
      await _openExec(node.data.name);
    }
  }

  Future<void> _openComposeEditor() async {
    final d = _detail;
    final api = _api;
    if (d == null || api == null) return;
    if (_dirty) {
      final saved = await _save(quiet: true);
      if (!saved || !mounted) return;
    }
    final nextDetail = await showModalBottomSheet<ProjectDetail>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ComposeYamlSheet(
        projectId: widget.id,
        initialCompose: _detail!.compose,
        api: api,
      ),
    );
    if (nextDetail == null || !mounted) return;
    setState(() {
      _detail = nextDetail;
      _dirty = false;
      _savedSnapshot = GraphSnapshot.capture(nextDetail.nodes, nextDetail.edges);
      _undoStack.clear();
      _redoStack.clear();
      _lastFitSize = null;
      _revision++;
    });
    _toast('compose.yaml 已保存并同步到画布');
  }

  Future<void> _openDeployHistory() async {
    final api = _api;
    if (api == null) return;
    final job = await showModalBottomSheet<Job>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => DeployHistorySheet(projectId: widget.id, api: api),
    );
    if (job != null && mounted) {
      await _pollJob(job);
    }
  }

  String get _displayTitle {
    final t = _detail?.title.trim() ?? '';
    return t.isNotEmpty ? t : widget.title;
  }

  Future<void> _renameProject() async {
    final current = _displayTitle;
    final existing =
        ref.read(projectsProvider).valueOrNull ?? const <ProjectSummary>[];
    final nextTitle = await showAppInputSheet(
      context,
      title: '重命名项目',
      subtitle: '修改项目显示名称（不影响服务器目录与容器）',
      fieldLabel: '项目名称',
      hintText: '输入新的显示名称',
      initialValue: current,
      confirmLabel: '保存',
      maxLength: 40,
      icon: AppIcons.edit,
      validator: (v) {
        if (existing.any(
          (p) =>
              p.id != widget.id &&
              p.title.trim().toLowerCase() == v.toLowerCase(),
        )) {
          return '已有同名项目「$v」，请更换名称';
        }
        return null;
      },
    );
    if (nextTitle == null || nextTitle == current || !mounted) return;
    try {
      await _api!.updateProject(widget.id, title: nextTitle);
      if (!mounted) return;
      unawaited(_load(preserveGraph: true));
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      _toast('已重命名为「$nextTitle」');
    } catch (e) {
      if (mounted) _toast('$e');
    }
  }

  Future<void> _openPinSettingsSheet() async {
    final info = _storeUpdate;
    final api = _api;
    if (info == null || api == null) return;
    final isMultiComp = info.components.length > 1;
    var pinAll = info.pinned;
    final pinComps = Map<String, bool>.from(info.pinnedComponents);
    var saving = false;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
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
                Text(
                  '版本固定 · ${info.appName}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '固定版本后不再提醒升级，防止误升级破坏兼容性',
                  style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '固定当前项目版本',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              isMultiComp
                                  ? '开启后锁定当前项目全部组件，不再推送升级提醒'
                                  : '开启后不再推送当前项目的新版本升级提醒',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: pinAll,
                        onChanged: (v) => setS(() => pinAll = v),
                      ),
                    ],
                  ),
                ),
                if (isMultiComp) ...[
                  const SizedBox(height: 12),
                  const Text(
                    '按组件单独固定',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final c in info.components) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  '当前版本：v${info.componentVersions[c.key] ?? c.defaultVersion}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: pinAll || (pinComps[c.key] == true),
                            onChanged: pinAll
                                ? null
                                : (v) => setS(() => pinComps[c.key] = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setS(() => saving = true);
                          try {
                            await api.updateStorePin(
                              widget.id,
                              pinned: pinAll,
                              pinnedComponents: pinComps,
                            );
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            setS(() => saving = false);
                            if (mounted) _toast('$e');
                          }
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(saving ? '保存中…' : '保存固定设置'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      await _loadStoreUpdate();
      _toast(pinAll ? '已固定当前版本，不再推送升级提醒' : '已更新版本固定设置');
    }
  }

  Future<void> _openStoreUpgradeSheet() async {
    final info = _storeUpdate;
    final api = _api;
    if (info == null || api == null) return;
    final job = await showModalBottomSheet<Job>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) =>
          StoreAppUpgradeSheet(projectId: widget.id, info: info, api: api),
    );
    if (job != null && mounted) {
      await _pollJob(job);
    }
  }

  Future<void> _confirmStopProject() async {
    final ok = await showAppConfirmDialog(
      context,
      title: '停止整个项目？',
      message: '确定停止「$_displayTitle」下的全部运行服务吗？数据与配置会保留。',
      confirmLabel: '停止项目',
      icon: AppIcons.stopCircle,
      tone: AppDialogTone.danger,
    );
    if (ok == true) {
      await _runJob(() => _api!.stop(widget.id));
    }
  }

  Future<void> _confirmDeleteProject() async {
    final ok = await showAppConfirmDialog(
      context,
      title: '删除项目？',
      message:
          '确定删除「$_displayTitle」吗？项目里的容器、网络和数据卷会一起移除，数据无法恢复。',
      confirmLabel: '删除项目',
      icon: AppIcons.delete,
      tone: AppDialogTone.danger,
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _api!.deleteProject(widget.id);
      if (!mounted) return;
      unawaited(ref.read(projectsProvider.notifier).silentRefresh());
      unawaited(ref.read(overviewProvider.notifier).silentRefresh());
      unawaited(ref.read(notificationsProvider.notifier).silentRefresh());
      AppToast.show(context, '已删除「$_displayTitle」');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _toast('$e');
      }
    }
  }

  /// 精简顶栏收拢后的「更多操作」菜单：生命周期、工具与高危操作分层清晰。
  Future<void> _showProjectMoreSheet({
    required bool hasRunning,
    required bool hasServices,
  }) async {
    final storeAvail = _storeUpdate?.available == true;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.ink.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Text(
                  '运行与升级',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
              _ServiceAction(
                icon: AppIcons.rocket,
                label: hasRunning ? '重新部署项目' : '部署启动项目',
                hint: hasServices ? '应用当前编排并启动全部服务' : '请先在画布添加至少一个节点',
                enabled: hasServices && !_busy,
                onTap: () => Navigator.pop(ctx, 'deploy'),
              ),
              _ServiceAction(
                icon: AppIcons.refresh,
                label: '重启全部服务',
                hint: hasRunning ? '重启当前运行中的容器' : '项目尚未运行，无法重启',
                enabled: hasRunning && !_busy,
                onTap: () => Navigator.pop(ctx, 'restart'),
              ),
              if (storeAvail)
                _ServiceAction(
                  icon: AppIcons.download,
                  label: '升级到 v${_storeUpdate!.latestVersion}',
                  hint: '发现新版本，支持自动备份数据卷后升级',
                  enabled: !_busy,
                  onTap: () => Navigator.pop(ctx, 'storeUpgrade'),
                ),
              _ServiceAction(
                icon: AppIcons.stopCircle,
                label: '停止全部服务',
                hint: hasRunning ? '停止本项目全部运行容器（数据保留）' : '项目当前未运行',
                enabled: hasRunning && !_busy,
                onTap: () => Navigator.pop(ctx, 'stop'),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Text(
                  '配置与工具',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
              _ServiceAction(
                icon: AppIcons.edit,
                label: '重命名项目',
                hint: '修改显示名称（不影响服务器目录与容器）',
                onTap: () => Navigator.pop(ctx, 'rename'),
              ),
              if (_storeUpdate?.managed == true)
                _ServiceAction(
                  icon: AppIcons.keyOff,
                  label: _storeUpdate!.anyPinned ? '版本固定设置（已启用）' : '版本固定设置',
                  hint: _storeUpdate!.pinned
                      ? '当前项目已固定版本号，不再推送升级提醒'
                      : '固定当前项目或指定组件版本，避免误升级',
                  onTap: () => Navigator.pop(ctx, 'storePin'),
                ),
              _ServiceAction(
                icon: AppIcons.list,
                label: '服务列表与单容器管理',
                hint: '查看运行状态、单容器启停、终端与数据库密码',
                onTap: () => Navigator.pop(ctx, 'services'),
              ),
              _ServiceAction(
                icon: AppIcons.folder,
                label: '项目文件管理',
                hint: '浏览与编辑项目目录下的文件',
                onTap: () => Navigator.pop(ctx, 'files'),
              ),
              _ServiceAction(
                icon: AppIcons.code,
                label: '编辑 compose.yaml',
                hint: '直接修改编排文件并同步到画布',
                onTap: () => Navigator.pop(ctx, 'yaml'),
              ),
              _ServiceAction(
                icon: AppIcons.history,
                label: '部署历史与回滚',
                hint: '查看过往版本记录并支持一键回滚',
                onTap: () => Navigator.pop(ctx, 'history'),
              ),
              if (_job != null)
                _ServiceAction(
                  icon: AppIcons.receipt,
                  label: '查看任务日志',
                  hint: '${_job!.kindLabel} · ${_job!.lines.length} 行输出',
                  onTap: () => Navigator.pop(ctx, 'joblog'),
                ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Text(
                  '危险操作',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
              _ServiceAction(
                icon: AppIcons.delete,
                label: '删除项目',
                hint: '移除容器、网络、数据卷和项目目录（不可恢复）',
                danger: true,
                enabled: !_busy,
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || picked == null) return;
    switch (picked) {
      case 'deploy':
        await _deployWithAutoSave();
      case 'restart':
        await _runJob(() => _api!.restartProject(widget.id));
      case 'storeUpgrade':
        await _openStoreUpgradeSheet();
      case 'storePin':
        await _openPinSettingsSheet();
      case 'rename':
        await _renameProject();
      case 'stop':
        await _confirmStopProject();
      case 'services':
        _showServices();
      case 'files':
        _openFiles();
      case 'yaml':
        await _openComposeEditor();
      case 'history':
        await _openDeployHistory();
      case 'joblog':
        _showJobLogsSheet();
      case 'delete':
        await _confirmDeleteProject();
    }
  }

  void _showJobLogsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ValueListenableBuilder<Job?>(
        valueListenable: _jobNotifier,
        builder: (context, job, _) {
          final current = job ?? _job;
          if (current == null) return const SizedBox.shrink();
          return Container(
            height: MediaQuery.sizeOf(context).height * 0.68,
            decoration: const BoxDecoration(
              color: Color(0xFF1E1B16),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (current.running)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    Text(
                      '${current.kindLabel}${current.running ? '中…' : current.succeeded ? '完成' : '失败'}',
                      style: const TextStyle(
                        fontSize: 15,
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
                const SizedBox(height: 6),
                Expanded(
                  child: ListView(
                    children: [
                      if (current.lines.isEmpty)
                        const Text(
                          '正在等待输出…',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white54,
                          ),
                        ),
                      for (final line in current.lines)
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
          );
        },
      ),
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    AppToast.show(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              if (_storeUpdate?.available == true) _storeUpdateBanner(),
              if (_connectMode) _connectModeBanner(),
              if (_disconnectMode) _disconnectModeBanner(),
              Expanded(child: _body()),
              if (_job != null) _jobBar(),
            ],
          ),
        ),
      ),
    );
  }

  /// 精简后的顶栏：仅保留返回、标题状态、1 个上下文主按钮和 `⋯` 更多菜单。
  Widget _header() {
    final hasRunning = _detail?.services.any((s) => s.running) ?? false;
    final hasServices = _detail?.services.isNotEmpty ?? false;
    final storeVer = _detail?.store?.version;
    final isPinnedBadge = _storeUpdate?.anyPinned == true;
    final d = _detail;
    final isErr = d != null && (d.phase == 'error' || d.phase == 'failed');
    final isWarn = d != null && d.phase == 'degraded';

    final statusSummary = d == null
        ? '加载中…'
        : d.statusText.isNotEmpty && d.phase != 'running'
        ? (d.statusReason.isNotEmpty && (isErr || isWarn)
              ? '${d.statusText} · ${d.statusReason}'
              : d.statusText)
        : '${d.services.where((s) => s.running).length}/${d.services.length} 个服务运行中';
    final subtitleText = _dirty
        ? '有未保存修改 · 点右上角保存'
        : _busy && _job != null
        ? '${_job!.kindLabel}中…'
        : d == null
        ? '加载中…'
        : '$statusSummary${storeVer != null && storeVer.isNotEmpty ? ' · v$storeVer' : ''}${isPinnedBadge ? ' · 已固定' : ''}';
    final subtitleColor = _dirty
        ? AppColors.accent
        : isErr
        ? AppColors.dangerInk
        : isWarn
        ? AppColors.warnInk
        : AppColors.inkMuted;

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 12, 6),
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
                  _displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  subtitleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: subtitleColor,
                    fontWeight: (_dirty || isErr)
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (_dirty)
            _HeaderPillButton(
              label: _saving ? '保存中…' : '保存',
              icon: AppIcons.save,
              primary: true,
              busy: _saving,
              onTap: () => unawaited(_save()),
            )
          else if (_busy)
            _HeaderPillButton(
              label: '进行中',
              spinning: true,
              onTap: _job == null ? null : _showJobLogsSheet,
            )
          else ...[
            if (_storeUpdate?.available == true) ...[
              _HeaderPillButton(
                label: '升级',
                icon: AppIcons.download,
                primary: true,
                backgroundColor: AppColors.okInk,
                onTap: _openStoreUpgradeSheet,
              ),
              const SizedBox(width: 6),
            ],
            _HeaderPillButton(
              label: hasRunning ? '重部署' : '部署',
              icon: AppIcons.rocket,
              primary: true,
              disabled: !hasServices,
              onTap: () => unawaited(_deployWithAutoSave()),
            ),
          ],
          const SizedBox(width: 4),
          IconButton(
            tooltip: '更多操作',
            onPressed: _detail == null
                ? null
                : () => _showProjectMoreSheet(
                    hasRunning: hasRunning,
                    hasServices: hasServices,
                  ),
            icon: const AppIcon(AppIcons.more, color: AppColors.ink, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _storeUpdateBanner() {
    final upd = _storeUpdate!;
    return GestureDetector(
      onTap: _busy ? null : _openStoreUpgradeSheet,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
        decoration: BoxDecoration(
          color: AppColors.okFill,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.okInk.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const AppIcon(AppIcons.download, size: 16, color: AppColors.okInk),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${upd.appName} 发现新版本 v${upd.latestVersion}（当前 v${upd.currentVersion}）· 支持备份后升级',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.okInk,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.okInk,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                '升级',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onAccent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _connectModeBanner() {
    final d = _detail;
    final srcName = _connectSourceId == null || d == null
        ? null
        : d.nodes
              .where((n) => n.id == _connectSourceId)
              .firstOrNull
              ?.data
              .name;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.infoFill,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.rocket, size: 15, color: AppColors.infoInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              srcName == null
                  ? '连线模式：点击一个起点节点（应用 / 数据库 / 域名）'
                  : '从「${srcName.isEmpty ? '待绑定域名' : srcName}」连线：点击绿色高亮的目标节点',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.infoInk,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _connectMode = false;
              _connectSourceId = null;
              _revision++;
            }),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }

  Widget _disconnectModeBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.dangerFill,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.linkOff, size: 15, color: AppColors.dangerInk),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '断开连线模式：点击连线中点的断开图标，或点击要断开的相连节点',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.dangerInk,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _disconnectMode = false;
              _revision++;
            }),
            child: const Text('完成'),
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
    if (d == null) return const SizedBox.shrink();

    return Stack(
      children: [
        if (_viewMode == 'list')
          _listView(d)
        else
          _canvasView(d),
        // 底部浮动工具栏（Thumb-friendly）
        Positioned(
          left: 14,
          right: 14,
          bottom: 10,
          child: Center(child: _bottomToolbar(d)),
        ),
      ],
    );
  }

  Widget _canvasView(ProjectDetail d) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        _canvasSize = size;
        final orientation = MediaQuery.orientationOf(context);
        if (_layoutOrientation != orientation && !_dirty) {
          _layoutOrientation = orientation;
          _autoLayout(d, orientation);
          _savedSnapshot = GraphSnapshot.capture(d.nodes, d.edges);
          _lastFitSize = null;
        }
        if (_lastFitSize != size) {
          _lastFitSize = size;
          _fit(d, size);
        }
        return Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _onTap(details.localPosition),
              onDoubleTapDown: (details) =>
                  _lastDoubleTapLocal = details.localPosition,
              onDoubleTap: _onDoubleTap,
              onLongPressStart: (details) => _onLongPress(details.localPosition),
              onScaleStart: _onScaleStart,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: (_) => _onScaleEnd(),
              child: CustomPaint(
                painter: _GraphPainter(
                  detail: d,
                  nodeSize: const Size(_nodeW, _nodeH),
                  offset: _offset,
                  scale: _scale,
                  revision: _revision,
                  selectedId: _selectedNodeId,
                  connectSourceId: _connectSourceId,
                  vertical: _isVertical,
                  disconnectMode: _disconnectMode,
                  wireSourceId: _wireSourceNode?.id,
                  wireEndWorld: _wireEndWorld,
                  wireHoverTargetId: _wireHoverTargetId,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            if (d.nodes.isEmpty)
              Center(
                child: IgnorePointer(
                  ignoring: false,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 28),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.glass,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0x8CFFFFFF)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '双击画布添加第一个节点',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '支持双击空白处添加应用/数据库/存储/域名，选中节点后直接拖动「+」连线，点击连线中点断开；也可以去应用商店选现成模板。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton(
                              onPressed: () => _addNodeAt(Offset.zero),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.onAccent,
                              ),
                              child: const Text('添加节点'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const AppStorePage(),
                                ),
                              ),
                              child: const Text('应用商店'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _listView(ProjectDetail d) {
    final order = {'domain': 0, 'app': 1, 'db': 2, 'volume': 3};
    final rows = [...d.nodes]
      ..sort((a, b) {
        final ka = normalizeNodeKind(a.type);
        final kb = normalizeNodeKind(b.type);
        final c = (order[ka] ?? 9).compareTo(order[kb] ?? 9);
        return c != 0 ? c : a.data.name.compareTo(b.data.name);
      });
    if (rows.isEmpty) {
      return Center(
        child: TextButton.icon(
          onPressed: () => _addNodeAt(Offset.zero),
          icon: const AppIcon(AppIcons.add, size: 16),
          label: const Text('还没有节点，点击添加'),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.paddingOf(context).bottom + AppBottomBar.contentBottomInset,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final n = rows[i];
        final svc = d.services
            .where((s) => s.name == n.data.name)
            .firstOrNull;
        final sub = nodeSubtitle(n, d.nodes, d.edges);
        return GestureDetector(
          onTap: () => _openNodeInspector(n),
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _selectedNodeId == n.id
                    ? AppColors.accent.withValues(alpha: 0.4)
                    : const Color(0x0D000000),
              ),
            ),
            child: Row(
              children: [
                _TypeIcon(type: n.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            n.data.name.isEmpty ? '待绑定域名' : n.data.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            nodeKindLabel(n.type),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.inkFaint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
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
                if (svc != null) ...[
                  const SizedBox(width: 8),
                  _StatePill(
                    state: svc.state,
                    health: svc.health,
                    abnormal: svc.abnormal,
                  ),
                ],
                const SizedBox(width: 4),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: AppColors.inkFaint,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bottomToolbar(ProjectDetail d) {
    final selectedNode = _selectedNodeId == null
        ? null
        : d.nodes.where((n) => n.id == _selectedNodeId).firstOrNull;

    if (_disconnectMode) {
      return Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.line),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A2B241B),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ToolBtn(
              icon: AppIcons.check,
              label: '完成断开',
              active: true,
              onTap: () => setState(() {
                _disconnectMode = false;
                _revision++;
              }),
            ),
          ],
        ),
      );
    }

    if (_viewMode == 'canvas' && selectedNode != null) {
      final attachedEdges = d.edges
          .where(
            (e) => e.source == selectedNode.id || e.target == selectedNode.id,
          )
          .toList();
      final svc = d.services
          .where((s) => s.name == selectedNode.data.name)
          .firstOrNull;
      final hasLogs = svc != null && svc.state.isNotEmpty;

      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1E2B241B),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ToolBtn(
                icon: AppIcons.edit,
                label: '编辑',
                onTap: () => _openNodeInspector(selectedNode),
              ),
              _ToolBtn(
                icon: AppIcons.addCircle,
                label: '关联',
                highlight: true,
                onTap: () => _openDownstreamPicker(
                  selectedNode,
                  _defaultDownstreamOffset(selectedNode),
                ),
              ),
              _ToolBtn(
                icon: AppIcons.linkOff,
                label: '断开',
                disabled: attachedEdges.isEmpty,
                onTap: () {
                  if (attachedEdges.length == 1) {
                    _removeEdgeImmediate(attachedEdges.single);
                  } else {
                    setState(() {
                      _disconnectMode = true;
                      _connectMode = false;
                      _connectSourceId = null;
                      _revision++;
                    });
                  }
                },
              ),
              Container(
                width: 1,
                height: 18,
                color: AppColors.line,
                margin: const EdgeInsets.symmetric(horizontal: 4),
              ),
              if (hasLogs)
                _ToolBtn(
                  icon: AppIcons.receipt,
                  label: '日志',
                  onTap: () => _showLogs(selectedNode.data.name),
                ),
              _ToolBtn(
                icon: AppIcons.layers,
                label: '复制',
                onTap: () => _duplicateNode(selectedNode),
              ),
              _ToolBtn(
                icon: AppIcons.delete,
                label: '删除',
                danger: true,
                onTap: () => _deleteNodeImmediate(selectedNode),
              ),
            ],
          ),
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => _addNodeAt(_canvasCenterWorld()),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const AppIcon(
                AppIcons.add,
                size: 20,
                color: AppColors.onAccent,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A2B241B),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ToolBtn(
                  icon: AppIcons.back,
                  label: '',
                  disabled: _undoStack.isEmpty,
                  onTap: _undo,
                ),
                _ToolBtn(
                  icon: AppIcons.chevronRight,
                  label: '',
                  disabled: _redoStack.isEmpty,
                  onTap: _redo,
                ),
                if (_viewMode == 'canvas') ...[
                  Container(
                    width: 1,
                    height: 18,
                    color: AppColors.line,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  _ToolBtn(
                    icon: AppIcons.layers,
                    label: '排版',
                    disabled: d.nodes.isEmpty,
                    onTap: () {
                      _recordUndo();
                      setState(() {
                        _autoLayout(d, MediaQuery.orientationOf(context));
                        if (_canvasSize != null) _fit(d, _canvasSize!);
                        _dirty = true;
                        _revision++;
                      });
                    },
                  ),
                  _ToolBtn(
                    icon: AppIcons.search,
                    label: '居中',
                    disabled: d.nodes.isEmpty,
                    onTap: () {
                      if (_canvasSize != null) {
                        setState(() {
                          _fit(d, _canvasSize!);
                          _revision++;
                        });
                      }
                    },
                  ),
                ],
                Container(
                  width: 1,
                  height: 18,
                  color: AppColors.line,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                ),
                _ToolBtn(
                  icon: _viewMode == 'canvas' ? AppIcons.list : AppIcons.layers,
                  label: _viewMode == 'canvas' ? '列表' : '画布',
                  onTap: () => setState(() {
                    _disconnectMode = false;
                    _viewMode = _viewMode == 'canvas' ? 'list' : 'canvas';
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  GraphNode? _hitNode(Offset world) {
    final d = _detail;
    if (d == null) return null;
    for (var i = d.nodes.length - 1; i >= 0; i--) {
      final n = d.nodes[i];
      final rect = Rect.fromCenter(
        center: Offset(n.x, n.y),
        width: _nodeW,
        height: _nodeH,
      );
      if (rect.contains(world)) return n;
    }
    return null;
  }

  GraphNode? _hitPlusHandle(Offset world) {
    final d = _detail;
    if (d == null || _selectedNodeId == null || _disconnectMode) return null;
    final sel = d.nodes.where((n) => n.id == _selectedNodeId).firstOrNull;
    if (sel == null || !canEmitOutgoing(sel.type)) return null;
    final center = selectedPlusHandleCenter(
      sel,
      const Size(_nodeW, _nodeH),
      vertical: _isVertical,
    );
    final tol = math.max(20.0, 26.0 / _scale);
    return (world - center).distance <= tol ? sel : null;
  }

  GraphNode? _hitNodeOutPort(Offset world) {
    final d = _detail;
    if (d == null || _disconnectMode) return null;
    final tol = math.max(16.0, 22.0 / _scale);
    for (var i = d.nodes.length - 1; i >= 0; i--) {
      final n = d.nodes[i];
      if (!canEmitOutgoing(n.type)) continue;
      final port = nodeOutPort(
        n,
        const Size(_nodeW, _nodeH),
        vertical: _isVertical,
      );
      if ((world - port).distance <= tol) return n;
    }
    return null;
  }

  void _onTap(Offset local) {
    final d = _detail;
    if (d == null) return;
    final world = (local - _offset) / _scale;

    if (_disconnectMode) {
      final sciEdge = hitTestEdgeScissors(
        world,
        d.nodes,
        d.edges,
        nodeSize: const Size(_nodeW, _nodeH),
        vertical: _isVertical,
        selectedNodeId: _selectedNodeId,
        disconnectMode: true,
        hitRadius: math.max(20.0, 24.0 / _scale),
      );
      if (sciEdge != null) {
        _removeEdgeImmediate(sciEdge);
        return;
      }
      final edge = hitTestEdge(
        world,
        d.nodes,
        d.edges,
        nodeSize: const Size(_nodeW, _nodeH),
        vertical: _isVertical,
      );
      if (edge != null) {
        _removeEdgeImmediate(edge);
        return;
      }
      final node = _hitNode(world);
      if (node != null && _selectedNodeId != null && node.id != _selectedNodeId) {
        final match = d.edges
            .where(
              (e) =>
                  (e.source == _selectedNodeId && e.target == node.id) ||
                  (e.source == node.id && e.target == _selectedNodeId),
            )
            .firstOrNull;
        if (match != null) {
          _removeEdgeImmediate(match);
        } else {
          _toast('该节点与当前节点没有连线');
        }
        return;
      }
      setState(() {
        _disconnectMode = false;
        _revision++;
      });
      return;
    }

    final plusSrc = _hitPlusHandle(world);
    if (plusSrc != null) {
      unawaited(
        _openDownstreamPicker(plusSrc, _defaultDownstreamOffset(plusSrc)),
      );
      return;
    }

    final sciEdge = hitTestEdgeScissors(
      world,
      d.nodes,
      d.edges,
      nodeSize: const Size(_nodeW, _nodeH),
      vertical: _isVertical,
      selectedNodeId: _selectedNodeId,
      hitRadius: math.max(18.0, 22.0 / _scale),
    );
    if (sciEdge != null) {
      _removeEdgeImmediate(sciEdge);
      return;
    }

    final node = _hitNode(world);

    if (_connectMode) {
      if (node == null) {
        setState(() {
          _connectMode = false;
          _connectSourceId = null;
          _revision++;
        });
        return;
      }
      if (_connectSourceId == null) {
        if (normalizeNodeKind(node.type) == 'volume') {
          _toast('存储节点不能作为起点，请选择应用、数据库或域名');
          return;
        }
        setState(() {
          _connectSourceId = node.id;
          _selectedNodeId = node.id;
          _revision++;
        });
      } else {
        _completeConnect(node.id);
      }
      return;
    }

    if (node != null) {
      if (_selectedNodeId == node.id) {
        unawaited(_openNodeInspector(node));
      } else {
        setState(() {
          _selectedNodeId = node.id;
          _revision++;
        });
      }
      return;
    }

    final edge = hitTestEdge(
      world,
      d.nodes,
      d.edges,
      nodeSize: const Size(_nodeW, _nodeH),
      vertical: _isVertical,
    );
    if (edge != null) {
      if (_selectedNodeId == edge.source || _selectedNodeId == edge.target) {
        unawaited(_confirmRemoveEdge(edge));
      } else {
        setState(() {
          _selectedNodeId = edge.source;
          _revision++;
        });
        _toast('点击连线中点断开图标可快速断线');
      }
      return;
    }

    if (_selectedNodeId != null) {
      setState(() {
        _selectedNodeId = null;
        _revision++;
      });
    }
  }

  void _onDoubleTap() {
    final local = _lastDoubleTapLocal;
    if (local == null) return;
    final world = (local - _offset) / _scale;
    final node = _hitNode(world);
    if (node != null) {
      unawaited(_openNodeInspector(node));
    } else {
      unawaited(_addNodeAt(world));
    }
  }

  void _onLongPress(Offset local) {
    final world = (local - _offset) / _scale;
    final node = _hitNode(world);
    if (node != null) {
      unawaited(_openNodeInspector(node));
    } else {
      unawaited(_addNodeAt(world));
    }
  }

  void _onScaleStart(ScaleStartDetails d) {
    _startFocal = d.focalPoint;
    _startOffset = _offset;
    _startScale = _scale;
    final world = (d.localFocalPoint - _offset) / _scale;
    _dragStartWorld = world;
    _dragRecorded = false;

    if (d.pointerCount == 1 && !_disconnectMode) {
      final wireSrc = _hitPlusHandle(world) ?? _hitNodeOutPort(world);
      if (wireSrc != null) {
        _wireSourceNode = wireSrc;
        _wireStartLocal = d.localFocalPoint;
        _wireEndWorld = world;
        _wireHoverTargetId = null;
        _dragNode = null;
        setState(() {
          _selectedNodeId = wireSrc.id;
          _revision++;
        });
        unawaited(HapticFeedback.lightImpact());
        return;
      }
    }

    _wireSourceNode = null;
    _dragNode = _hitNode(world);
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final detail = _detail;
    if (_wireSourceNode != null) {
      if (d.pointerCount > 1) {
        setState(() {
          _wireSourceNode = null;
          _wireStartLocal = null;
          _wireEndWorld = null;
          _wireHoverTargetId = null;
          _revision++;
        });
      } else if (detail != null) {
        final world = (d.localFocalPoint - _offset) / _scale;
        String? snapId;
        for (var i = detail.nodes.length - 1; i >= 0; i--) {
          final n = detail.nodes[i];
          if (n.id == _wireSourceNode!.id) continue;
          final inflated = Rect.fromCenter(
            center: Offset(n.x, n.y),
            width: _nodeW + 26,
            height: _nodeH + 26,
          );
          if (!inflated.contains(world)) continue;
          final check = connectCanvasNodesSmart(
            nodes: detail.nodes,
            edges: detail.edges,
            firstId: _wireSourceNode!.id,
            secondId: n.id,
          );
          if (check.edge != null) {
            snapId = n.id;
            break;
          }
        }
        if (snapId != null && snapId != _wireHoverTargetId) {
          unawaited(HapticFeedback.selectionClick());
        }
        setState(() {
          _wireEndWorld = world;
          _wireHoverTargetId = snapId;
          _revision++;
        });
        return;
      }
    }

    if (d.pointerCount == 1 && _dragNode != null && _dragStartWorld != null) {
      if (!_dragRecorded) {
        _recordUndo();
        _dragRecorded = true;
      }
      final world = (d.localFocalPoint - _offset) / _scale;
      final delta = world - _dragStartWorld!;
      setState(() {
        _dragNode!.x += delta.dx;
        _dragNode!.y += delta.dy;
        _selectedNodeId = _dragNode!.id;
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

  void _onScaleEnd() {
    _dragNode = null;
    _dragRecorded = false;
    final src = _wireSourceNode;
    if (src == null) return;
    final endWorld = _wireEndWorld;
    final hoverId = _wireHoverTargetId;
    final startLocal = _wireStartLocal;
    final movedPx = (startLocal != null && endWorld != null)
        ? ((endWorld * _scale + _offset) - startLocal).distance
        : 999.0;

    if (movedPx < 10) {
      setState(() {
        _wireSourceNode = null;
        _wireStartLocal = null;
        _wireEndWorld = null;
        _wireHoverTargetId = null;
        _revision++;
      });
      unawaited(_openDownstreamPicker(src, _defaultDownstreamOffset(src)));
      return;
    }

    if (hoverId != null) {
      setState(() {
        _wireSourceNode = null;
        _wireStartLocal = null;
        _wireEndWorld = null;
        _wireHoverTargetId = null;
        _revision++;
      });
      _connectSmart(src.id, hoverId);
      return;
    }

    final hitOther = endWorld == null ? null : _hitNode(endWorld);
    if (hitOther != null && hitOther.id != src.id) {
      setState(() {
        _wireSourceNode = null;
        _wireStartLocal = null;
        _wireEndWorld = null;
        _wireHoverTargetId = null;
        _revision++;
      });
      _connectSmart(src.id, hitOther.id);
      return;
    }

    if (endWorld != null) {
      unawaited(
        _openDownstreamPicker(src, endWorld, keepPreviewWire: true),
      );
      return;
    }

    setState(() {
      _wireSourceNode = null;
      _wireStartLocal = null;
      _wireEndWorld = null;
      _wireHoverTargetId = null;
      _revision++;
    });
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
              '项目服务',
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
                trailing: _StatePill(
                  state: s.state,
                  health: s.health,
                  abnormal: s.abnormal,
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _showServiceActions(s);
                },
              ),
            if (services.isEmpty)
              const Text(
                '还没有服务，双击画布或点底部「+ 节点」添加',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showServiceActions(ServiceState s) async {
    final node = _detail?.nodes
        .where((n) => n.data.name == s.name)
        .firstOrNull;
    if (node != null) {
      await _openNodeInspector(node);
      return;
    }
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
                    s.image.isEmpty ? s.type : s.image,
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
              hint: '最近 200 行',
              onTap: () => Navigator.of(ctx).pop('logs'),
            ),
            _ServiceAction(
              icon: AppIcons.terminal,
              label: '执行命令',
              hint: '在服务容器里跑一条命令',
              onTap: () => Navigator.of(ctx).pop('exec'),
            ),
            if (normalizeNodeKind(s.type) == 'db')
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
              const SizedBox(height: 10),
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
                    fontFamily: 'monospace',
                    color: Color(0xFFD7D3CD),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: password));
                  if (ctx.mounted) AppToast.show(ctx, '密码已复制');
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
                child: const Text('复制密码'),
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
    final statusTitle =
        '${job.kindLabel}${job.running ? '中…' : job.succeeded ? '完成' : '失败'}';
    return GestureDetector(
      onTap: _showJobLogsSheet,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: job.running
                ? AppColors.accent.withValues(alpha: 0.35)
                : job.succeeded
                ? AppColors.okInk.withValues(alpha: 0.35)
                : AppColors.dangerInk.withValues(alpha: 0.35),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x142B241B),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: job.running
                  ? const CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: AppColors.accent,
                    )
                  : AppIcon(
                      job.succeeded ? AppIcons.checkCircle : AppIcons.errorFill,
                      size: 16,
                      color: job.succeeded ? AppColors.okInk : AppColors.dangerInk,
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    statusTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    last.isEmpty ? '正在等待执行日志…' : last,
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
            const Text(
              '日志 ›',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
            if (!job.running) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => setState(() {
                  _job = null;
                  _jobNotifier.value = null;
                }),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: AppIcon(
                    AppIcons.close,
                    size: 14,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderPillButton extends StatelessWidget {
  const _HeaderPillButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
    this.backgroundColor,
    this.busy = false,
    this.spinning = false,
    this.disabled = false,
  });

  final String label;
  final VoidCallback? onTap;
  final AppIconData? icon;
  final bool primary;
  final Color? backgroundColor;
  final bool busy;
  final bool spinning;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final off = disabled || busy;
    final bg = primary
        ? (off
              ? AppColors.inkFaint.withValues(alpha: 0.35)
              : (backgroundColor ?? AppColors.accent))
        : AppColors.glass;
    final fg = primary
        ? AppColors.onAccent
        : (off ? AppColors.inkFaint : AppColors.ink);
    return GestureDetector(
      onTap: off ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: primary ? null : Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (spinning || busy)
              Padding(
                padding: const EdgeInsets.only(right: 5),
                child: SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.7,
                    color: fg,
                  ),
                ),
              )
            else if (icon != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: AppIcon(icon!, size: 14, color: fg),
              ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.highlight = false,
    this.danger = false,
    this.disabled = false,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool highlight;
  final bool danger;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? AppColors.accent
        : highlight
        ? AppColors.accent.withValues(alpha: 0.12)
        : danger && !disabled
        ? AppColors.dangerFill
        : Colors.transparent;
    final fg = active
        ? AppColors.onAccent
        : disabled
        ? AppColors.inkFaint
        : danger
        ? AppColors.dangerInk
        : highlight
        ? AppColors.accent
        : AppColors.ink;
    return GestureDetector(
      onTap: disabled ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: label.isEmpty ? 8 : 9,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 14, color: fg),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({
    required this.state,
    this.health = '',
    this.abnormal = false,
  });

  final String state;
  final String health;
  final bool abnormal;

  @override
  Widget build(BuildContext context) {
    final (fill, ink, label) = switch (state) {
      'running' when health == 'unhealthy' || abnormal => (
        AppColors.dangerFill,
        AppColors.dangerInk,
        '运行异常',
      ),
      'running' when health == 'starting' => (
        AppColors.infoFill,
        AppColors.infoInk,
        '启动中',
      ),
      'running' => (AppColors.okFill, AppColors.okInk, '运行中'),
      'paused' => (AppColors.warnFill, AppColors.warnInk, '已暂停'),
      'restarting' => (AppColors.warnFill, AppColors.warnInk, '重启中'),
      'dead' => (AppColors.dangerFill, AppColors.dangerInk, '异常退出'),
      'exited' when abnormal => (
        AppColors.dangerFill,
        AppColors.dangerInk,
        '异常退出',
      ),
      'exited' => (const Color(0x142B241B), AppColors.inkMuted, '已停止'),
      'created' => (AppColors.infoFill, AppColors.infoInk, '未启动'),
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

(AppIconData, Color) _nodeVisual(String type) =>
    switch (normalizeNodeKind(type)) {
      'domain' => (AppIcons.globe, AppColors.infoInk),
      'db' => (AppIcons.database, AppColors.warnInk),
      'volume' => (AppIcons.folder, const Color(0xFF7B61FF)),
      _ => (AppIcons.server, AppColors.accent),
    };

class _TypeIcon extends StatelessWidget {
  const _TypeIcon({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _nodeVisual(type);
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
    required this.selectedId,
    required this.connectSourceId,
    required this.vertical,
    required this.disconnectMode,
    this.wireSourceId,
    this.wireEndWorld,
    this.wireHoverTargetId,
  });

  final ProjectDetail detail;
  final Size nodeSize;
  final Offset offset;
  final double scale;
  final int revision;
  final String? selectedId;
  final String? connectSourceId;
  final bool vertical;
  final bool disconnectMode;
  final String? wireSourceId;
  final Offset? wireEndWorld;
  final String? wireHoverTargetId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale, scale);

    // 1. 点阵画布背景（参考 LibTV，随画布平移缩放）
    if (scale >= 0.35) {
      const step = 28.0;
      final worldLeft = -offset.dx / scale;
      final worldTop = -offset.dy / scale;
      final worldRight = (size.width - offset.dx) / scale;
      final worldBottom = (size.height - offset.dy) / scale;
      final startX = (worldLeft / step).floor() * step;
      final startY = (worldTop / step).floor() * step;
      final dotPaint = Paint()..color = AppColors.ink.withValues(alpha: 0.085);
      for (var x = startX; x <= worldRight; x += step) {
        for (var y = startY; y <= worldBottom; y += step) {
          canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
        }
      }
    }

    final byId = {for (final n in detail.nodes) n.id: n};
    final activeConnectSrc = wireSourceId != null
        ? byId[wireSourceId!]
        : (connectSourceId != null ? byId[connectSourceId!] : null);

    final edgeMidsToDraw = <({Offset mid, bool highlighted})>[];

    // 2. 端口锚定三次贝塞尔连线 + 清晰箭头
    for (final e in detail.edges) {
      final a = byId[e.source];
      final b = byId[e.target];
      if (a == null || b == null) continue;
      final start = nodeOutPort(a, nodeSize, vertical: vertical);
      final end = nodeInPort(b, nodeSize, vertical: vertical);
      final bz = edgeBezierPoints(start, end, vertical: vertical);
      final isRelated =
          disconnectMode ||
          (selectedId != null &&
              (e.source == selectedId || e.target == selectedId));

      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isRelated ? 2.1 : 1.6
        ..strokeCap = StrokeCap.round
        ..color = disconnectMode
            ? AppColors.dangerInk.withValues(alpha: 0.85)
            : isRelated
            ? AppColors.accent
            : const Color(0x785E564C);

      final path = Path()
        ..moveTo(bz.p0.dx, bz.p0.dy)
        ..cubicTo(bz.p1.dx, bz.p1.dy, bz.p2.dx, bz.p2.dy, bz.p3.dx, bz.p3.dy);
      canvas.drawPath(path, stroke);

      final tangent = bz.p3 - bz.p2;
      final angle = tangent.distance > 0.5
          ? math.atan2(tangent.dy, tangent.dx)
          : math.atan2(bz.p3.dy - bz.p0.dy, bz.p3.dx - bz.p0.dx);
      const arrow = 6.5;
      final arrowPath = Path()
        ..moveTo(bz.p3.dx, bz.p3.dy)
        ..lineTo(
          bz.p3.dx - arrow * math.cos(angle - 0.48),
          bz.p3.dy - arrow * math.sin(angle - 0.48),
        )
        ..lineTo(
          bz.p3.dx - arrow * math.cos(angle + 0.48),
          bz.p3.dy - arrow * math.sin(angle + 0.48),
        )
        ..close();
      canvas.drawPath(
        arrowPath,
        Paint()
          ..style = PaintingStyle.fill
          ..color = stroke.color,
      );

      if (isRelated) {
        edgeMidsToDraw.add((mid: bz.mid, highlighted: disconnectMode));
      }
    }

    // 3. 节点卡片 + 状态圆点 + 端口圆点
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
          ..color = const Color(0x18000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawRRect(r, Paint()..color = Colors.white);

      final isSource = wireSourceId == n.id || connectSourceId == n.id;
      final isSnapHover = wireHoverTargetId == n.id;
      final isValidTarget =
          activeConnectSrc != null &&
          n.id != activeConnectSrc.id &&
          connectCanvasNodesSmart(
                nodes: detail.nodes,
                edges: detail.edges,
                firstId: activeConnectSrc.id,
                secondId: n.id,
              ).edge !=
              null;
      final isSelected = selectedId == n.id;

      final borderColor = isSnapHover
          ? AppColors.okInk
          : isSource
          ? AppColors.accent
          : isValidTarget
          ? AppColors.okInk.withValues(alpha: 0.78)
          : isSelected
          ? AppColors.accent.withValues(alpha: 0.85)
          : const Color(0x282B241B);
      final borderWidth =
          (isSnapHover || isSource || isValidTarget || isSelected) ? 2.1 : 1.1;

      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..color = borderColor,
      );

      final (icon, color) = _nodeVisual(n.type);
      final iconCenter = Offset(rect.left + 25, rect.center.dy);
      canvas.drawCircle(
        iconCenter,
        14,
        Paint()..color = color.withValues(alpha: 0.14),
      );
      paintAppIcon(canvas, icon, iconCenter, color, 15);

      final titleText = n.data.name.isEmpty ? '待绑定域名' : n.data.name;
      final titlePainter = TextPainter(
        text: TextSpan(
          text: titleText,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: nodeSize.width - 66);

      final subText = nodeSubtitle(n, detail.nodes, detail.edges);
      final subPainter = TextPainter(
        text: TextSpan(
          text: subText,
          style: const TextStyle(
            fontSize: 9.5,
            color: AppColors.inkMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: nodeSize.width - 62);

      final blockH = titlePainter.height + 2 + subPainter.height;
      final topY = rect.center.dy - blockH / 2;
      titlePainter.paint(canvas, Offset(rect.left + 46, topY));
      subPainter.paint(
        canvas,
        Offset(rect.left + 46, topY + titlePainter.height + 2),
      );

      final state = detail.services
          .where((s) => s.name == n.data.name)
          .firstOrNull;
      if (state != null) {
        final dotColor = state.abnormal || state.state == 'dead'
            ? AppColors.dangerInk
            : state.state == 'restarting' || state.state == 'paused'
            ? AppColors.warnInk
            : state.running && state.health == 'starting'
            ? AppColors.infoInk
            : state.running
            ? AppColors.okInk
            : AppColors.inkFaint;
        canvas.drawCircle(
          Offset(rect.right - 11, rect.top + 11),
          4,
          Paint()..color = dotColor,
        );
      }

      // 入口小端口点
      if (canAcceptIncoming(n.type)) {
        final inPort = nodeInPort(n, nodeSize, vertical: vertical);
        final rPort = isSnapHover ? 6.5 : isValidTarget ? 5.5 : 4.0;
        canvas.drawCircle(
          inPort,
          rPort,
          Paint()
            ..color = isSnapHover
                ? AppColors.okInk
                : isValidTarget
                ? AppColors.okFill
                : Colors.white,
        );
        canvas.drawCircle(
          inPort,
          rPort,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = (isSnapHover || isValidTarget)
                ? AppColors.okInk
                : const Color(0x455E564C),
        );
      }

      // 出口可拖拽端口点
      if (canEmitOutgoing(n.type)) {
        final outPort = nodeOutPort(n, nodeSize, vertical: vertical);
        final activePort = isSource || isSelected;
        canvas.drawCircle(outPort, activePort ? 5.2 : 4.2, Paint()..color = Colors.white);
        canvas.drawCircle(
          outPort,
          activePort ? 3.4 : 2.6,
          Paint()
            ..color = activePort
                ? AppColors.accent
                : AppColors.accent.withValues(alpha: 0.72),
        );
      }
    }

    // 4. 实时拖线预览（拖到目标节点上吸附变绿，拖到空白处橙色提示）
    if (wireSourceId != null && wireEndWorld != null) {
      final srcNode = byId[wireSourceId!];
      if (srcNode != null) {
        final start = nodeOutPort(srcNode, nodeSize, vertical: vertical);
        final hoverTarget = wireHoverTargetId == null
            ? null
            : byId[wireHoverTargetId!];
        final end = hoverTarget != null
            ? nodeInPort(hoverTarget, nodeSize, vertical: vertical)
            : wireEndWorld!;
        final bz = edgeBezierPoints(start, end, vertical: vertical);
        final previewColor = hoverTarget != null
            ? AppColors.okInk
            : AppColors.accent;
        final previewPath = Path()
          ..moveTo(bz.p0.dx, bz.p0.dy)
          ..cubicTo(bz.p1.dx, bz.p1.dy, bz.p2.dx, bz.p2.dy, bz.p3.dx, bz.p3.dy);
        canvas.drawPath(
          previewPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..color = previewColor,
        );
        canvas.drawCircle(end, 5.5, Paint()..color = previewColor);
        canvas.drawCircle(
          end,
          8.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = previewColor.withValues(alpha: 0.35),
        );
      }
    }

    // 5. 选中节点外侧的「+」快捷拖拽手柄（LibTV 风格）
    if (selectedId != null && !disconnectMode && wireSourceId == null) {
      final sel = byId[selectedId!];
      if (sel != null && canEmitOutgoing(sel.type)) {
        final outPort = nodeOutPort(sel, nodeSize, vertical: vertical);
        final handleCenter = selectedPlusHandleCenter(
          sel,
          nodeSize,
          vertical: vertical,
        );
        canvas.drawLine(
          outPort,
          handleCenter,
          Paint()
            ..strokeWidth = 1.8
            ..color = AppColors.accent.withValues(alpha: 0.65),
        );
        canvas.drawCircle(
          handleCenter + const Offset(0, 2),
          12.5,
          Paint()
            ..color = AppColors.accent.withValues(alpha: 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawCircle(handleCenter, 12, Paint()..color = AppColors.accent);
        canvas.drawCircle(
          handleCenter,
          12,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = Colors.white,
        );
        paintAppIcon(canvas, AppIcons.add, handleCenter, Colors.white, 13.5);
      }
    }

    // 6. 连线中点的断开（✂️）小圆徽章
    for (final item in edgeMidsToDraw) {
      canvas.drawCircle(
        item.mid + const Offset(0, 1.5),
        11.5,
        Paint()
          ..color = const Color(0x22000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(item.mid, 11, Paint()..color = Colors.white);
      canvas.drawCircle(
        item.mid,
        11,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = item.highlighted
              ? AppColors.dangerInk
              : AppColors.accent.withValues(alpha: 0.55),
      );
      paintAppIcon(
        canvas,
        AppIcons.linkOff,
        item.mid,
        item.highlighted ? AppColors.dangerInk : AppColors.ink,
        11.5,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) =>
      oldDelegate.detail != detail ||
      oldDelegate.nodeSize != nodeSize ||
      oldDelegate.offset != offset ||
      oldDelegate.scale != scale ||
      oldDelegate.revision != revision ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.connectSourceId != connectSourceId ||
      oldDelegate.vertical != vertical ||
      oldDelegate.disconnectMode != disconnectMode ||
      oldDelegate.wireSourceId != wireSourceId ||
      oldDelegate.wireEndWorld != wireEndWorld ||
      oldDelegate.wireHoverTargetId != wireHoverTargetId;
}

class _ServiceAction extends StatelessWidget {
  const _ServiceAction({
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              AppIcon(icon, size: 18, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: danger && enabled
                            ? AppColors.dangerInk
                            : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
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
