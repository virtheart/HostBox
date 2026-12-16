import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/project_graph_ops.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_dialogs.dart';
import 'app_toast.dart';

Widget _sheetGrabber() => Center(
  child: Container(
    width: 36,
    height: 4,
    decoration: BoxDecoration(
      color: AppColors.line,
      borderRadius: BorderRadius.circular(2),
    ),
  ),
);

InputDecoration _fieldDeco(String label, {String? hint, String? helper}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 2,
      labelStyle: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint),
      helperStyle: const TextStyle(fontSize: 10.5, color: AppColors.inkMuted),
      filled: true,
      fillColor: AppColors.canvas,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
      ),
    );

/// 添加节点弹窗：选择节点类型后在画布指定坐标创建。
class AddNodeSheet extends StatelessWidget {
  const AddNodeSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetGrabber(),
            const SizedBox(height: 14),
            const Text(
              '添加画布节点',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '提示：双击画布空白处添加节点；选中节点后拖动「+」手柄连线，或点连线中点断开。',
              style: TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 14),
            _AddTile(
              icon: AppIcons.server,
              color: AppColors.accent,
              title: '应用容器',
              subtitle: 'Docker 镜像或 Git 仓库构建，可开放端口与环境变量',
              onTap: () => Navigator.pop(context, (type: 'app', engine: '')),
            ),
            const SizedBox(height: 8),
            for (final eng in dbEngines) ...[
              _AddTile(
                icon: AppIcons.database,
                color: AppColors.warnInk,
                title: '${eng.label} 数据库',
                subtitle: '${eng.defaultImage}:${eng.defaultTag} · 默认端口 ${eng.defaultPort}',
                onTap: () =>
                    Navigator.pop(context, (type: 'db', engine: eng.id)),
              ),
              const SizedBox(height: 8),
            ],
            _AddTile(
              icon: AppIcons.folder,
              color: const Color(0xFF7B61FF),
              title: '存储卷',
              subtitle: '持久化数据目录，可挂载给应用或数据库',
              onTap: () => Navigator.pop(context, (type: 'volume', engine: '')),
            ),
            const SizedBox(height: 8),
            _AddTile(
              icon: AppIcons.globe,
              color: AppColors.infoInk,
              title: '绑定域名',
              subtitle: '自动申请 HTTPS 证书并转发到应用端口',
              onTap: () => Navigator.pop(context, (type: 'domain', engine: '')),
            ),
          ],
        ),
      ),
    );
  }
}

/// 拖线到空白处或点击「+」手柄时弹出的智能关联弹窗（参考 LibTV 添加下游节点）。
class DownstreamConnectSheet extends StatelessWidget {
  const DownstreamConnectSheet({
    super.key,
    required this.source,
    required this.existingNodes,
    required this.edges,
  });

  final GraphNode source;
  final List<GraphNode> existingNodes;
  final List<GraphEdge> edges;

  @override
  Widget build(BuildContext context) {
    final kind = normalizeNodeKind(source.type);
    final srcLabel = source.data.name.isEmpty ? '待绑定域名' : source.data.name;
    final compatibleExisting = [
      for (final n in existingNodes)
        if (n.id != source.id &&
            connectCanvasNodesSmart(
                  nodes: existingNodes,
                  edges: edges,
                  firstId: source.id,
                  secondId: n.id,
                ).edge !=
                null)
          n,
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetGrabber(),
            const SizedBox(height: 14),
            const Text(
              '添加关联节点',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '从「$srcLabel」创建新节点或连接画布上已有的兼容节点',
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
            ),
            if (compatibleExisting.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                '连接到已有节点',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final target in compatibleExisting)
                    GestureDetector(
                      onTap: () => Navigator.pop(context, (
                        existingTarget: target,
                        createType: null,
                        createEngine: null,
                      )),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              switch (normalizeNodeKind(target.type)) {
                                'domain' => AppIcons.globe,
                                'db' => AppIcons.database,
                                'volume' => AppIcons.folder,
                                _ => AppIcons.server,
                              },
                              size: 14,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              target.data.name.isEmpty
                                  ? '待绑定域名'
                                  : target.data.name,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '· ${nodeKindLabel(target.type)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            const Text(
              '新建并自动连接',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            if (kind == 'domain' || kind == 'volume') ...[
              _AddTile(
                icon: AppIcons.server,
                color: AppColors.accent,
                title: kind == 'volume' ? '应用容器（挂载此存储）' : '应用容器',
                subtitle: 'Docker 镜像或 Git 仓库构建，可开放端口与环境变量',
                onTap: () => Navigator.pop(context, (
                  existingTarget: null,
                  createType: 'app',
                  createEngine: '',
                )),
              ),
              const SizedBox(height: 8),
            ],
            if (kind == 'app' || kind == 'volume') ...[
              for (final eng in dbEngines) ...[
                _AddTile(
                  icon: AppIcons.database,
                  color: AppColors.warnInk,
                  title: kind == 'volume'
                      ? '${eng.label} 数据库（挂载此存储）'
                      : '${eng.label} 数据库',
                  subtitle:
                      '${eng.defaultImage}:${eng.defaultTag} · 默认端口 ${eng.defaultPort}',
                  onTap: () => Navigator.pop(context, (
                    existingTarget: null,
                    createType: 'db',
                    createEngine: eng.id,
                  )),
                ),
                const SizedBox(height: 8),
              ],
            ],
            if (kind == 'app' || kind == 'db') ...[
              _AddTile(
                icon: AppIcons.folder,
                color: const Color(0xFF7B61FF),
                title: '存储卷',
                subtitle: '持久化数据目录，自动挂载到「$srcLabel」',
                onTap: () => Navigator.pop(context, (
                  existingTarget: null,
                  createType: 'volume',
                  createEngine: '',
                )),
              ),
              const SizedBox(height: 8),
            ],
            if (kind == 'app')
              _AddTile(
                icon: AppIcons.globe,
                color: AppColors.infoInk,
                title: '绑定域名（上游）',
                subtitle: '自动申请 HTTPS 证书并转发到此应用',
                onTap: () => Navigator.pop(context, (
                  existingTarget: null,
                  createType: 'domain',
                  createEngine: '',
                )),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final AppIconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: AppIcon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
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
              size: 14,
              color: AppColors.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class NodeInspectorResult {
  const NodeInspectorResult({
    this.deleted = false,
    this.startConnect = false,
    this.openLogs = false,
    this.openTerminal = false,
    this.containerChanged = false,
    this.updatedData,
    this.retargetAppId,
    this.removedEdgeIds = const [],
  });

  final bool deleted;
  final bool startConnect;
  final bool openLogs;
  final bool openTerminal;
  final bool containerChanged;
  final GraphNodeData? updatedData;
  final String? retargetAppId;
  final List<String> removedEdgeIds;
}

class _PortDraft {
  _PortDraft(int publicPort, int privatePort)
    : publicCtrl = TextEditingController(
        text: publicPort > 0 ? '$publicPort' : '',
      ),
      privateCtrl = TextEditingController(
        text: privatePort > 0 ? '$privatePort' : '',
      );

  final TextEditingController publicCtrl;
  final TextEditingController privateCtrl;

  void dispose() {
    publicCtrl.dispose();
    privateCtrl.dispose();
  }
}

class _EnvDraft {
  _EnvDraft(String key, String value)
    : keyCtrl = TextEditingController(text: key),
      valCtrl = TextEditingController(text: value);

  final TextEditingController keyCtrl;
  final TextEditingController valCtrl;

  void dispose() {
    keyCtrl.dispose();
    valCtrl.dispose();
  }
}

/// 节点完整配置面板：与 Web 右侧属性栏功能一致。
class NodeInspectorSheet extends StatefulWidget {
  const NodeInspectorSheet({
    super.key,
    required this.node,
    required this.allNodes,
    required this.edges,
    required this.services,
    required this.domains,
    required this.projectId,
    required this.api,
  });

  final GraphNode node;
  final List<GraphNode> allNodes;
  final List<GraphEdge> edges;
  final List<ServiceState> services;
  final List<DomainInfo> domains;
  final int projectId;
  final HostboxApi api;

  @override
  State<NodeInspectorSheet> createState() => _NodeInspectorSheetState();
}

class _NodeInspectorSheetState extends State<NodeInspectorSheet> {
  late final String _kind;
  late final TextEditingController _name;
  late final TextEditingController _image;
  late final TextEditingController _git;
  late final TextEditingController _tag;
  late final TextEditingController _mount;
  late String _engine;
  late int _domainPort;
  String? _retargetAppId;
  late final List<_PortDraft> _ports;
  late final List<_EnvDraft> _envs;
  final Set<String> _removedEdgeIds = {};
  String? _dbPassword;
  bool _loadingPwd = false;
  bool _containerBusy = false;
  bool _containerChanged = false;
  String? _overrideContainerState;

  @override
  void initState() {
    super.initState();
    _kind = normalizeNodeKind(widget.node.type);
    final d = widget.node.data;
    _name = TextEditingController(text: d.name);
    _image = TextEditingController(text: d.image);
    _git = TextEditingController(text: d.git);
    _tag = TextEditingController(text: d.tag);
    _mount = TextEditingController(text: d.mount);
    _engine = d.engine.isEmpty ? 'mysql' : d.engine;
    _domainPort = d.port;
    _ports = [for (final p in d.ports) _PortDraft(p.public, p.private)];
    _envs = [for (final e in d.env.entries) _EnvDraft(e.key, e.value)];

    if (_kind == 'domain') {
      final edge = widget.edges
          .where((e) => e.source == widget.node.id)
          .firstOrNull;
      _retargetAppId = edge?.target;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _image.dispose();
    _git.dispose();
    _tag.dispose();
    _mount.dispose();
    for (final p in _ports) {
      p.dispose();
    }
    for (final e in _envs) {
      e.dispose();
    }
    super.dispose();
  }

  List<GraphNode> get _apps =>
      widget.allNodes.where((n) => normalizeNodeKind(n.type) == 'app').toList();

  List<int> _targetPortsFor(String? appId) {
    if (appId == null || appId.isEmpty) return const [];
    final app = _apps.where((a) => a.id == appId).firstOrNull;
    if (app == null) return const [];
    final list = app.data.ports.map((p) => p.private).where((p) => p > 0).toList();
    return list.isEmpty ? const [80] : list;
  }

  GraphNodeData _buildUpdatedData() {
    if (_kind == 'domain') {
      return widget.node.data.copyWith(
        name: normalizeDomainHost(_name.text),
        port: _domainPort,
      );
    }
    final cleanName = _name.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9-]'), '');
    final finalName = cleanName.isEmpty ? widget.node.data.name : cleanName;

    if (_kind == 'app') {
      final ports = <GraphPort>[];
      for (final p in _ports) {
        final priv = int.tryParse(p.privateCtrl.text.trim()) ?? 0;
        final pub = int.tryParse(p.publicCtrl.text.trim()) ?? 0;
        if (priv > 0) ports.add(GraphPort(private: priv, public: pub));
      }
      final envMap = <String, String>{};
      for (final e in _envs) {
        final k = e.keyCtrl.text.trim();
        if (k.isNotEmpty) envMap[k] = e.valCtrl.text;
      }
      return widget.node.data.copyWith(
        name: finalName,
        image: _image.text.trim(),
        git: _git.text.trim(),
        ports: ports,
        env: envMap,
      );
    }
    if (_kind == 'db') {
      return widget.node.data.copyWith(
        name: finalName,
        engine: _engine,
        tag: _tag.text.trim(),
      );
    }
    return widget.node.data.copyWith(
      name: finalName,
      mount: _mount.text.trim(),
    );
  }

  Future<void> _readDbPassword() async {
    setState(() => _loadingPwd = true);
    try {
      final pwd = await widget.api.projectPassword(
        widget.projectId,
        widget.node.data.name,
      );
      if (!mounted) return;
      setState(() => _dbPassword = pwd.isEmpty ? '（未找到或尚未生成）' : pwd);
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _loadingPwd = false);
    }
  }

  Future<void> _actContainer(ServiceState service, String action) async {
    final cid = service.containerId ?? '';
    if (cid.isEmpty || _containerBusy) return;
    if (action == 'stop') {
      final ok = await showAppConfirmDialog(
        context,
        title: '停止容器 ${service.name}？',
        message: '仅停止这一个容器服务，项目内其他容器不受影响。',
        confirmLabel: '确认停止',
        icon: AppIcons.power,
        tone: AppDialogTone.danger,
      );
      if (ok != true || !mounted) return;
    }

    setState(() => _containerBusy = true);
    try {
      if (action == 'recreate') {
        await widget.api.recreateContainer(cid);
      } else {
        await widget.api.containerAction(cid, action);
      }
      if (!mounted) return;
      final nextState = switch (action) {
        'stop' => 'exited',
        'start' || 'restart' || 'unpause' || 'recreate' => 'running',
        _ => service.state,
      };
      setState(() {
        _containerChanged = true;
        _overrideContainerState = nextState;
      });
      final label = switch (action) {
        'start' => '已启动',
        'stop' => '已停止',
        'restart' => '已重启',
        'unpause' => '已恢复',
        'recreate' => '已重建',
        _ => '操作完成',
      };
      AppToast.show(context, '${service.name} $label');
    } catch (e) {
      if (mounted) AppToast.show(context, '$e');
    } finally {
      if (mounted) setState(() => _containerBusy = false);
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showAppConfirmDialog(
      context,
      title: '删除这个节点？',
      message:
          '确定从画布移除「${widget.node.data.name.isEmpty ? nodeKindLabel(_kind) : widget.node.data.name}」及相关连线吗？保存并部署后生效。',
      confirmLabel: '删除节点',
      icon: AppIcons.delete,
      tone: AppDialogTone.danger,
    );
    if (ok == true && mounted) {
      Navigator.pop(context, const NodeInspectorResult(deleted: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.services
        .where((s) => s.name == widget.node.data.name)
        .firstOrNull;
    final effectiveState = _overrideContainerState ?? service?.state ?? '';
    final isRunning = effectiveState == 'running';
    final isPaused = effectiveState == 'paused';
    final cert = widget.domains
        .where((d) => d.host == widget.node.data.name)
        .firstOrNull;
    final relatedEdges = widget.edges
        .where(
          (e) =>
              !_removedEdgeIds.contains(e.id) &&
              (e.source == widget.node.id || e.target == widget.node.id),
        )
        .toList();
    final byId = {for (final n in widget.allNodes) n.id: n};
    final targetPorts = _targetPortsFor(_retargetAppId);
    if (_kind == 'domain' &&
        _retargetAppId != null &&
        targetPorts.isNotEmpty &&
        !targetPorts.contains(_domainPort)) {
      _domainPort = targetPorts.first;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              _sheetGrabber(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 14, 8),
                child: Row(
                  children: [
                    Text(
                      '${nodeKindLabel(_kind)}属性',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (service != null)
                      Builder(
                        builder: (context) {
                          final abnormal =
                              (_overrideContainerState == null &&
                                  service.abnormal) ||
                              effectiveState == 'dead';
                          final (fill, ink, text) = abnormal
                              ? (
                                  AppColors.dangerFill,
                                  AppColors.dangerInk,
                                  service.health == 'unhealthy'
                                      ? '不健康'
                                      : '异常退出',
                                )
                              : isRunning && service.health == 'starting'
                              ? (AppColors.infoFill, AppColors.infoInk, '启动中')
                              : isRunning
                              ? (AppColors.okFill, AppColors.okInk, '运行中')
                              : isPaused
                              ? (AppColors.warnFill, AppColors.warnInk, '已暂停')
                              : effectiveState == 'restarting'
                              ? (AppColors.warnFill, AppColors.warnInk, '重启中')
                              : effectiveState == 'exited'
                              ? (AppColors.canvas, AppColors.inkMuted, '已停止')
                              : effectiveState == 'created'
                              ? (AppColors.infoFill, AppColors.infoInk, '未启动')
                              : (AppColors.canvas, AppColors.inkMuted, '未部署');
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: fill,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              text,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                          );
                        },
                      ),
                    const Spacer(),
                    if (_kind != 'volume')
                      TextButton.icon(
                        onPressed: () => Navigator.pop(
                          context,
                          NodeInspectorResult(
                            startConnect: true,
                            updatedData: _buildUpdatedData(),
                            retargetAppId: _retargetAppId,
                            removedEdgeIds: _removedEdgeIds.toList(),
                          ),
                        ),
                        icon: const AppIcon(
                          AppIcons.rocket,
                          size: 15,
                          color: AppColors.accent,
                        ),
                        label: const Text('去连线'),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if ((_kind == 'app' || _kind == 'db') &&
                          service != null &&
                          (service.containerId ?? '').isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '单容器快捷控制',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (isRunning) ...[
                                    _ActionChip(
                                      icon: AppIcons.stopCircle,
                                      label: '停止',
                                      danger: true,
                                      busy: _containerBusy,
                                      onTap: () => _actContainer(service, 'stop'),
                                    ),
                                    _ActionChip(
                                      icon: AppIcons.refresh,
                                      label: '重启',
                                      busy: _containerBusy,
                                      onTap: () =>
                                          _actContainer(service, 'restart'),
                                    ),
                                    _ActionChip(
                                      icon: AppIcons.layers,
                                      label: '重建',
                                      busy: _containerBusy,
                                      onTap: () =>
                                          _actContainer(service, 'recreate'),
                                    ),
                                  ] else if (isPaused) ...[
                                    _ActionChip(
                                      icon: AppIcons.play,
                                      label: '恢复',
                                      primary: true,
                                      busy: _containerBusy,
                                      onTap: () =>
                                          _actContainer(service, 'unpause'),
                                    ),
                                    _ActionChip(
                                      icon: AppIcons.stopCircle,
                                      label: '停止',
                                      danger: true,
                                      busy: _containerBusy,
                                      onTap: () => _actContainer(service, 'stop'),
                                    ),
                                  ] else ...[
                                    _ActionChip(
                                      icon: AppIcons.play,
                                      label: '启动',
                                      primary: true,
                                      busy: _containerBusy,
                                      onTap: () =>
                                          _actContainer(service, 'start'),
                                    ),
                                    _ActionChip(
                                      icon: AppIcons.layers,
                                      label: '重建',
                                      busy: _containerBusy,
                                      onTap: () =>
                                          _actContainer(service, 'recreate'),
                                    ),
                                  ],
                                  _ActionChip(
                                    icon: AppIcons.receipt,
                                    label: '日志',
                                    busy: _containerBusy,
                                    onTap: () => Navigator.pop(
                                      context,
                                      NodeInspectorResult(
                                        openLogs: true,
                                        containerChanged: _containerChanged,
                                      ),
                                    ),
                                  ),
                                  _ActionChip(
                                    icon: AppIcons.terminal,
                                    label: '终端',
                                    busy: _containerBusy || !isRunning,
                                    onTap: () => Navigator.pop(
                                      context,
                                      NodeInspectorResult(
                                        openTerminal: true,
                                        containerChanged: _containerChanged,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_kind == 'domain') ...[
                        TextField(
                          controller: _name,
                          keyboardType: TextInputType.url,
                          decoration: _fieldDeco(
                            '域名',
                            hint: 'www.example.com',
                            helper: '先在 DNS 把 A 记录指向这台服务器；保存后自动签发 HTTPS 证书。',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _apps.any((a) => a.id == _retargetAppId)
                              ? _retargetAppId
                              : null,
                          decoration: _fieldDeco('转发到应用'),
                          items: [
                            for (final a in _apps)
                              DropdownMenuItem(
                                value: a.id,
                                child: Text(a.data.name),
                              ),
                          ],
                          onChanged: (v) {
                            setState(() {
                              _retargetAppId = v;
                              final ports = _targetPortsFor(v);
                              if (ports.isNotEmpty) _domainPort = ports.first;
                            });
                          },
                        ),
                        if (_retargetAppId != null && targetPorts.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            initialValue: targetPorts.contains(_domainPort)
                                ? _domainPort
                                : targetPorts.first,
                            decoration: _fieldDeco('应用容器端口'),
                            items: [
                              for (final p in targetPorts)
                                DropdownMenuItem(value: p, child: Text('$p')),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _domainPort = v);
                            },
                          ),
                        ],
                        if (cert != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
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
                                        cert.url,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      Text(
                                        cert.cert == 'issued'
                                            ? 'HTTPS 已签发 · 剩余 ${cert.expiresInDays} 天'
                                            : '证书状态：${cert.cert}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    final u = Uri.tryParse(cert.url);
                                    if (u != null) {
                                      launchUrl(
                                        u,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                  child: const Text('打开'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ] else ...[
                        TextField(
                          controller: _name,
                          decoration: _fieldDeco(
                            '服务名称',
                            hint: '小写字母、数字和连字符',
                          ),
                        ),
                      ],
                      if (_kind == 'app') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _image,
                          decoration: _fieldDeco(
                            'Docker 镜像',
                            hint: 'nginx:alpine',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _git,
                          decoration: _fieldDeco(
                            'Git 仓库地址（可选）',
                            hint: 'https://github.com/user/repo.git',
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Text(
                              '端口映射（服务器 → 容器）',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => setState(
                                () => _ports.add(_PortDraft(0, 8080)),
                              ),
                              icon: const AppIcon(AppIcons.add, size: 15),
                              label: const Text('添加端口'),
                            ),
                          ],
                        ),
                        for (var i = 0; i < _ports.length; i++) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _ports[i].publicCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: _fieldDeco('宿主机', hint: '不开放'),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Text('→'),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _ports[i].privateCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: _fieldDeco('容器端口', hint: '80'),
                                ),
                              ),
                              IconButton(
                                onPressed: () => setState(() {
                                  _ports.removeAt(i).dispose();
                                }),
                                icon: const AppIcon(
                                  AppIcons.delete,
                                  size: 16,
                                  color: AppColors.dangerInk,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Text(
                              '环境变量',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () => setState(
                                () => _envs.add(_EnvDraft('', '')),
                              ),
                              icon: const AppIcon(AppIcons.add, size: 15),
                              label: const Text('添加变量'),
                            ),
                          ],
                        ),
                        for (var i = 0; i < _envs.length; i++) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _envs[i].keyCtrl,
                                  decoration: _fieldDeco('KEY'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _envs[i].valCtrl,
                                  decoration: _fieldDeco('VALUE'),
                                ),
                              ),
                              IconButton(
                                onPressed: () => setState(() {
                                  _envs.removeAt(i).dispose();
                                }),
                                icon: const AppIcon(
                                  AppIcons.delete,
                                  size: 16,
                                  color: AppColors.dangerInk,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                      if (_kind == 'db') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue:
                              dbEngines.any((e) => e.id == _engine)
                                  ? _engine
                                  : dbEngines.first.id,
                          decoration: _fieldDeco('数据库引擎'),
                          items: [
                            for (final e in dbEngines)
                              DropdownMenuItem(value: e.id, child: Text(e.label)),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _engine = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _tag,
                          decoration: _fieldDeco('镜像版本 Tag', hint: '留空使用默认版本'),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.canvas,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _dbPassword == null
                                      ? '数据库自动生成密码'
                                      : '密码：$_dbPassword',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _loadingPwd
                                    ? null
                                    : () async {
                                        if (_dbPassword == null) {
                                          await _readDbPassword();
                                        } else {
                                          await Clipboard.setData(
                                            ClipboardData(text: _dbPassword!),
                                          );
                                          if (context.mounted) {
                                            AppToast.show(context, '已复制数据库密码');
                                          }
                                        }
                                      },
                                child: Text(
                                  _loadingPwd
                                      ? '读取中…'
                                      : (_dbPassword == null ? '查看密码' : '复制'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_kind == 'volume') ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _mount,
                          decoration: _fieldDeco(
                            '挂载路径',
                            hint: '/var/lib/data',
                          ),
                        ),
                      ],
                      if (relatedEdges.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Text(
                          '节点连线关系',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final e in relatedEdges)
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.canvas,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.source == widget.node.id
                                        ? '连向 → ${byId[e.target]?.data.name ?? e.target}'
                                        : '来自 ← ${byId[e.source]?.data.name ?? e.source}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(
                                    () => _removedEdgeIds.add(e.id),
                                  ),
                                  child: const Text(
                                    '断开',
                                    style: TextStyle(color: AppColors.dangerInk),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (service != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.pop(
                                  context,
                                  NodeInspectorResult(
                                    openLogs: true,
                                    containerChanged: _containerChanged,
                                  ),
                                ),
                                icon: const AppIcon(AppIcons.receipt, size: 16),
                                label: const Text('查看日志'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: isRunning
                                    ? () => Navigator.pop(
                                        context,
                                        NodeInspectorResult(
                                          openTerminal: true,
                                          containerChanged: _containerChanged,
                                        ),
                                      )
                                    : null,
                                icon: const AppIcon(
                                  AppIcons.terminal,
                                  size: 16,
                                ),
                                label: const Text('打开终端'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    OutlinedButton(
                      onPressed: _confirmDelete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.dangerInk,
                        side: const BorderSide(color: AppColors.dangerFill),
                        minimumSize: const Size(88, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text('删除'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(
                          context,
                          NodeInspectorResult(
                            containerChanged: _containerChanged,
                            updatedData: _buildUpdatedData(),
                            retargetAppId: _retargetAppId,
                            removedEdgeIds: _removedEdgeIds.toList(),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.onAccent,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          '应用配置',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 编辑 compose.yaml 并同步回画布。
class ComposeYamlSheet extends StatefulWidget {
  const ComposeYamlSheet({
    super.key,
    required this.projectId,
    required this.initialCompose,
    required this.api,
  });

  final int projectId;
  final String initialCompose;
  final HostboxApi api;

  @override
  State<ComposeYamlSheet> createState() => _ComposeYamlSheetState();
}

class _ComposeYamlSheetState extends State<ComposeYamlSheet> {
  late final TextEditingController _ctrl;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialCompose);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final d = await widget.api.project(widget.projectId);
      if (!mounted) return;
      _ctrl.text = d.compose;
      AppToast.show(context, '已重新读取最新 compose.yaml');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final d = await widget.api.saveCompose(widget.projectId, _ctrl.text);
      if (!mounted) return;
      Navigator.pop(context, d);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetGrabber(),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    '编辑 compose.yaml',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _busy ? null : _reload,
                    child: const Text('重新读取'),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.dangerInk,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                height: 300,
                child: TextField(
                  controller: _ctrl,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.ink,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.canvas,
                    contentPadding: const EdgeInsets.all(12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: Text(_busy ? '保存中…' : '保存并同步到画布'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 部署历史与回滚列表。
class DeployHistorySheet extends StatefulWidget {
  const DeployHistorySheet({
    super.key,
    required this.projectId,
    required this.api,
  });

  final int projectId;
  final HostboxApi api;

  @override
  State<DeployHistorySheet> createState() => _DeployHistorySheetState();
}

class _DeployHistorySheetState extends State<DeployHistorySheet> {
  List<DeployRecord>? _items;
  String? _error;
  int? _rollingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.api.projectDeploys(widget.projectId);
      if (!mounted) return;
      setState(() {
        _items = list;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _rollback(DeployRecord r) async {
    final ok = await showAppConfirmDialog(
      context,
      title: '回滚到第 #${r.id} 次部署？',
      message: '会恢复当时保存的 compose.yaml 并重新部署。',
      confirmLabel: '确认回滚',
      icon: AppIcons.history,
      tone: AppDialogTone.accent,
    );
    if (ok != true || !mounted) return;
    setState(() => _rollingId = r.id);
    try {
      final job = await widget.api.rollbackProject(widget.projectId, r.id);
      if (!mounted) return;
      Navigator.pop(context, job);
    } catch (e) {
      if (mounted) {
        setState(() => _rollingId = null);
        AppToast.show(context, '$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetGrabber(),
              const SizedBox(height: 14),
              const Text(
                '部署历史与回滚',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.dangerInk),
                  ),
                )
              else if (items == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    '还没有部署记录。点击右上角火箭部署后会自动保存记录。',
                    style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final r = items[i];
                      final color = r.succeeded
                          ? AppColors.okInk
                          : r.failed
                          ? AppColors.dangerInk
                          : AppColors.warnInk;
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '#${r.id}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        r.succeeded
                                            ? '成功'
                                            : r.failed
                                            ? '失败'
                                            : '进行中',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: color,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${r.actor} · ${relativeTime(r.createdAt)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (r.message.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      r.message,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _rollingId != null
                                  ? null
                                  : () => _rollback(r),
                              child: Text(
                                _rollingId == r.id ? '回滚中…' : '回滚',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.danger = false,
    this.busy = false,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  final bool danger;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bg = primary
        ? AppColors.accent
        : danger
        ? AppColors.dangerFill
        : AppColors.surface;
    final fg = primary
        ? AppColors.onAccent
        : danger
        ? AppColors.dangerInk
        : AppColors.ink;
    return Opacity(
      opacity: busy ? 0.5 : 1,
      child: GestureDetector(
        onTap: busy ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: primary || danger ? Colors.transparent : AppColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, size: 14, color: fg),
              const SizedBox(width: 5),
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
      ),
    );
  }
}

/// 应用商店模板升级弹窗：支持选择目标版本并默认开启自动备份。
class StoreAppUpgradeSheet extends StatefulWidget {
  const StoreAppUpgradeSheet({
    super.key,
    required this.projectId,
    required this.info,
    required this.api,
  });

  final int projectId;
  final StoreUpdateInfo info;
  final HostboxApi api;

  @override
  State<StoreAppUpgradeSheet> createState() => _StoreAppUpgradeSheetState();
}

class _StoreAppUpgradeSheetState extends State<StoreAppUpgradeSheet> {
  late String _targetVersion;
  late final Map<String, String> _compVersions;
  bool _backup = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _targetVersion = widget.info.latestVersion.isNotEmpty
        ? widget.info.latestVersion
        : (widget.info.versions.isNotEmpty
              ? widget.info.versions.first.version
              : '');
    _compVersions = {
      for (final c in widget.info.components)
        c.key: widget.info.pinnedComponents[c.key] == true
            ? (widget.info.componentVersions[c.key] ?? c.defaultVersion)
            : (c.versions.isNotEmpty ? c.versions.first : c.defaultVersion),
    };
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final job = await widget.api.upgradeStoreApp(
        widget.projectId,
        targetVersion: _targetVersion,
        backup: _backup,
        componentVersions: _compVersions.isEmpty ? null : _compVersions,
      );
      if (!mounted) return;
      Navigator.pop(context, job);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final versions = widget.info.versions;
    final comps = widget.info.components;
    final selectedMeta =
        versions.where((v) => v.version == _targetVersion).firstOrNull;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetGrabber(),
            const SizedBox(height: 14),
            Text(
              '升级 ${widget.info.appName}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '当前已安装 v${widget.info.currentVersion}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.dangerInk,
                ),
              ),
            ],
            if (comps.isNotEmpty) ...[
              for (var i = 0; i < comps.length; i++) ...[
                const SizedBox(height: 12),
                Builder(
                  builder: (_) {
                    final c = comps[i];
                    final isPinned =
                        widget.info.pinnedComponents[c.key] == true;
                    final curVer = widget.info.componentVersions[c.key] ?? '';
                    final sel = _compVersions[c.key] ?? c.versions.firstOrNull;
                    return DropdownButtonFormField<String>(
                      initialValue: c.versions.contains(sel)
                          ? sel
                          : c.versions.firstOrNull,
                      decoration: _fieldDeco(
                        isPinned ? '${c.name}（已固定，默认保持原版）' : c.name,
                      ),
                      items: [
                        for (var vi = 0; vi < c.versions.length; vi++)
                          DropdownMenuItem(
                            value: c.versions[vi],
                            child: Text(
                              'v${c.versions[vi]}${vi == 0 ? ' (最新)' : ''}${curVer == c.versions[vi] ? ' · 当前' : ''}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _compVersions[c.key] = v;
                          if (i == 0) _targetVersion = v;
                        });
                      },
                    );
                  },
                ),
              ],
            ] else if (versions.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: versions.any((v) => v.version == _targetVersion)
                    ? _targetVersion
                    : versions.first.version,
                decoration: _fieldDeco('选择目标版本'),
                items: [
                  for (final v in versions)
                    DropdownMenuItem(
                      value: v.version,
                      child: Text(
                        'v${v.version}${v.version == widget.info.latestVersion ? '（最新）' : ''}',
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _targetVersion = v);
                },
              ),
            ],
            if ((selectedMeta?.notes ?? widget.info.notes).isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  selectedMeta?.notes.isNotEmpty == true
                      ? selectedMeta!.notes
                      : widget.info.notes,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '升级前自动备份数据（推荐）',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '自动备份配置、.env 及 Docker 数据卷后再重建容器',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _backup,
                    onChanged: (v) => setState(() => _backup = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: Text(
                _busy
                    ? '正在启动升级…'
                    : (_backup ? '自动备份并升级' : '直接升级'),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
