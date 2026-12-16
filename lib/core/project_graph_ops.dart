import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'models.dart';

class DbEngineSpec {
  const DbEngineSpec({
    required this.id,
    required this.label,
    required this.defaultPort,
    required this.defaultImage,
    required this.defaultTag,
  });

  final String id;
  final String label;
  final int defaultPort;
  final String defaultImage;
  final String defaultTag;
}

const List<DbEngineSpec> dbEngines = [
  DbEngineSpec(
    id: 'mysql',
    label: 'MySQL',
    defaultPort: 3306,
    defaultImage: 'mysql',
    defaultTag: '8.4',
  ),
  DbEngineSpec(
    id: 'postgres',
    label: 'PostgreSQL',
    defaultPort: 5432,
    defaultImage: 'postgres',
    defaultTag: '17',
  ),
  DbEngineSpec(
    id: 'redis',
    label: 'Redis',
    defaultPort: 6379,
    defaultImage: 'redis',
    defaultTag: '8',
  ),
  DbEngineSpec(
    id: 'mongo',
    label: 'MongoDB',
    defaultPort: 27017,
    defaultImage: 'mongo',
    defaultTag: '8',
  ),
];

const String connectRuleHint = '应用可以连数据库和存储，数据库可以连存储，域名连到应用';

String normalizeNodeKind(String type) => switch (type) {
  'database' => 'db',
  'storage' => 'volume',
  _ => type,
};

String nodeKindLabel(String type) => switch (normalizeNodeKind(type)) {
  'domain' => '域名',
  'db' => '数据库',
  'volume' => '存储',
  _ => '应用',
};

bool canEmitOutgoing(String type) => normalizeNodeKind(type) != 'volume';

bool canAcceptIncoming(String type) => normalizeNodeKind(type) != 'domain';

/// 节点出口锚点：竖屏为底边中点，横屏为右边中点。
Offset nodeOutPort(GraphNode n, Size nodeSize, {required bool vertical}) =>
    vertical
    ? Offset(n.x, n.y + nodeSize.height / 2)
    : Offset(n.x + nodeSize.width / 2, n.y);

/// 节点入口锚点：竖屏为顶边中点，横屏为左边中点。
Offset nodeInPort(GraphNode n, Size nodeSize, {required bool vertical}) =>
    vertical
    ? Offset(n.x, n.y - nodeSize.height / 2)
    : Offset(n.x - nodeSize.width / 2, n.y);

/// 选中节点外侧的「+」快捷拖拽手柄圆心（LibTV 风格）。
Offset selectedPlusHandleCenter(
  GraphNode n,
  Size nodeSize, {
  required bool vertical,
  double distance = 22.0,
}) {
  final port = nodeOutPort(n, nodeSize, vertical: vertical);
  return vertical ? port + Offset(0, distance) : port + Offset(distance, 0);
}

/// 计算起止点之间的三次贝塞尔控制点及 t=0.5 中点。
({Offset p0, Offset p1, Offset p2, Offset p3, Offset mid}) edgeBezierPoints(
  Offset start,
  Offset end, {
  required bool vertical,
}) {
  final Offset p1;
  final Offset p2;
  if (vertical) {
    final dy = end.dy - start.dy;
    final d = dy >= 0
        ? math.max(32.0, dy * 0.48)
        : math.max(48.0, dy.abs() * 0.45);
    p1 = Offset(start.dx, start.dy + d);
    p2 = Offset(end.dx, end.dy - d);
  } else {
    final dx = end.dx - start.dx;
    final d = dx >= 0
        ? math.max(32.0, dx * 0.48)
        : math.max(48.0, dx.abs() * 0.45);
    p1 = Offset(start.dx + d, start.dy);
    p2 = Offset(end.dx - d, end.dy);
  }
  final mid = Offset(
    0.125 * start.dx + 0.375 * p1.dx + 0.375 * p2.dx + 0.125 * end.dx,
    0.125 * start.dy + 0.375 * p1.dy + 0.375 * p2.dy + 0.125 * end.dy,
  );
  return (p0: start, p1: p1, p2: p2, p3: end, mid: mid);
}

/// 智能双向连线：若 A->B 不合法但 B->A 合法（如应用拖向域名，或存储拖向应用），自动纠正方向。
({GraphEdge? edge, String? error, int? autoDomainPort}) connectCanvasNodesSmart({
  required List<GraphNode> nodes,
  required List<GraphEdge> edges,
  required String firstId,
  required String secondId,
}) {
  GraphNode? a;
  GraphNode? b;
  for (final n in nodes) {
    if (n.id == firstId) a = n;
    if (n.id == secondId) b = n;
  }
  if (a != null &&
      b != null &&
      !canConnectNodes(a.type, b.type) &&
      canConnectNodes(b.type, a.type)) {
    return connectCanvasNodes(
      nodes: nodes,
      edges: edges,
      sourceId: secondId,
      targetId: firstId,
    );
  }
  return connectCanvasNodes(
    nodes: nodes,
    edges: edges,
    sourceId: firstId,
    targetId: secondId,
  );
}

/// 与 Web 端 `canConnect` 保持完全一致的连接规则。
bool canConnectNodes(String sourceType, String targetType) {
  final s = normalizeNodeKind(sourceType);
  final t = normalizeNodeKind(targetType);
  return (s == 'app' && (t == 'db' || t == 'volume')) ||
      (s == 'db' && t == 'volume') ||
      (s == 'domain' && t == 'app');
}

/// 整理域名写法：去掉协议、认证段、路径查询、端口和末尾点。
String normalizeDomainHost(String raw) {
  var h = raw.trim().toLowerCase();
  h = h.replaceFirst(RegExp(r'^[a-z]+://'), '');
  h = h.replaceFirst(RegExp(r'^.*@'), '');
  h = h.replaceFirst(RegExp(r'[/?#].*$'), '');
  h = h.replaceFirst(RegExp(r':\d+$'), '');
  h = h.replaceFirst(RegExp(r'\.+$'), '');
  return h;
}

String uniqueNodeName(List<GraphNode> nodes, String base) {
  final taken = {for (final n in nodes) n.data.name};
  if (!taken.contains(base)) return base;
  for (var i = 2; ; i++) {
    final candidate = '$base-$i';
    if (!taken.contains(candidate)) return candidate;
  }
}

var _idSeq = 0;

String randomGraphId(String prefix) {
  _idSeq = (_idSeq + 1) % 100000;
  final ms = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final rnd = math.Random().nextInt(0xFFFFF).toRadixString(36);
  return '${prefix}_${ms}_$_idSeq$rnd';
}

/// 在指定世界坐标创建一个新节点（名称自动避重）。
GraphNode createCanvasNode({
  required String type,
  required List<GraphNode> existing,
  required double x,
  required double y,
  String engine = '',
}) {
  final kind = normalizeNodeKind(type);
  switch (kind) {
    case 'db':
      final eng = engine.isEmpty ? 'mysql' : engine;
      final name = uniqueNodeName(existing, eng);
      return GraphNode(
        id: randomGraphId('n'),
        type: 'db',
        x: x,
        y: y,
        data: GraphNodeData(name: name, engine: eng),
      );
    case 'volume':
      final name = uniqueNodeName(existing, 'data');
      return GraphNode(
        id: randomGraphId('n'),
        type: 'volume',
        x: x,
        y: y,
        data: GraphNodeData(name: name),
      );
    case 'domain':
      return GraphNode(
        id: randomGraphId('n'),
        type: 'domain',
        x: x,
        y: y,
        data: const GraphNodeData(name: ''),
      );
    default:
      final name = uniqueNodeName(existing, 'web');
      return GraphNode(
        id: randomGraphId('n'),
        type: 'app',
        x: x,
        y: y,
        data: GraphNodeData(
          name: name,
          image: 'nginx:alpine',
          ports: const [GraphPort(private: 80, public: 0)],
          env: const {},
        ),
      );
  }
}

/// 校验并创建一条连线；域名连应用时自动推荐目标应用的第一个内部端口。
({GraphEdge? edge, String? error, int? autoDomainPort}) connectCanvasNodes({
  required List<GraphNode> nodes,
  required List<GraphEdge> edges,
  required String sourceId,
  required String targetId,
}) {
  if (sourceId == targetId) {
    return (edge: null, error: '不能把节点连到自己', autoDomainPort: null);
  }
  GraphNode? src;
  GraphNode? dst;
  for (final n in nodes) {
    if (n.id == sourceId) src = n;
    if (n.id == targetId) dst = n;
  }
  if (src == null || dst == null) {
    return (edge: null, error: '节点不存在', autoDomainPort: null);
  }
  if (!canConnectNodes(src.type, dst.type)) {
    return (edge: null, error: connectRuleHint, autoDomainPort: null);
  }
  if (edges.any((e) => e.source == sourceId && e.target == targetId)) {
    return (edge: null, error: '这两个节点已经连好了', autoDomainPort: null);
  }
  if (normalizeNodeKind(src.type) == 'domain' &&
      edges.any((e) => e.source == sourceId)) {
    return (
      edge: null,
      error: '一个域名只能连到一个应用。要换应用，请先删掉原来的连线或在属性里改连目标',
      autoDomainPort: null,
    );
  }

  int? autoPort;
  if (normalizeNodeKind(src.type) == 'domain') {
    final ports = dst.data.ports.map((p) => p.private).where((p) => p > 0).toList();
    if (!ports.contains(src.data.port)) {
      autoPort = ports.isEmpty ? 80 : ports.first;
    }
  }

  return (
    edge: GraphEdge(id: randomGraphId('e'), source: sourceId, target: targetId),
    error: null,
    autoDomainPort: autoPort,
  );
}

/// 保存或部署前校验域名节点是否已连到应用（未填域名允许作为待绑定草稿保留）。
String? validateDomainNodes(List<GraphNode> nodes, List<GraphEdge> edges) {
  for (final n in nodes) {
    if (normalizeNodeKind(n.type) != 'domain') continue;
    if (!edges.any((e) => e.source == n.id)) {
      return '域名节点还没有连到应用：请连线或在其属性里选择转发目标。';
    }
  }
  return null;
}

/// 与 Web 端 `subtitle` 保持一致的节点副标题。
String nodeSubtitle(
  GraphNode node,
  List<GraphNode> allNodes,
  List<GraphEdge> edges,
) {
  final kind = normalizeNodeKind(node.type);
  final svc = node.data;
  if (kind == 'domain') {
    GraphNode? target;
    for (final e in edges) {
      if (e.source == node.id) {
        for (final n in allNodes) {
          if (n.id == e.target) {
            target = n;
            break;
          }
        }
        break;
      }
    }
    if (target == null) return '连到一个应用后可用域名访问';
    final portText = svc.port > 0 ? ':${svc.port}' : '';
    return 'HTTPS → ${target.data.name}$portText';
  }
  if (kind == 'app') {
    if (svc.git.isNotEmpty) return 'Git 构建 · ${svc.git}';
    if (svc.build.isNotEmpty) return '本地构建 · ${svc.build}';
    return svc.image.isEmpty ? '还没有填镜像' : svc.image;
  }
  if (kind == 'db') {
    final spec = dbEngines.where((e) => e.id == svc.engine).firstOrNull;
    final repo = spec?.defaultImage ?? (svc.engine.isEmpty ? 'mysql' : svc.engine);
    final tag = svc.tag.isNotEmpty ? svc.tag : (spec?.defaultTag ?? 'latest');
    return '$repo:$tag';
  }
  final mount = svc.mount.isEmpty ? '默认路径' : svc.mount;
  return '存储 · $mount';
}

/// 判断手势点击是否命中了哪条贝塞尔连线（用于选中连线或删线）。
GraphEdge? hitTestEdge(
  Offset worldPoint,
  List<GraphNode> nodes,
  List<GraphEdge> edges, {
  double threshold = 18.0,
  Size? nodeSize,
  bool vertical = false,
}) {
  final byId = {for (final n in nodes) n.id: n};
  GraphEdge? best;
  var bestDist = threshold;

  for (final e in edges) {
    final a = byId[e.source];
    final b = byId[e.target];
    if (a == null || b == null) continue;
    final Offset p0;
    final Offset p1;
    final Offset p2;
    final Offset p3;
    if (nodeSize != null) {
      final start = nodeOutPort(a, nodeSize, vertical: vertical);
      final end = nodeInPort(b, nodeSize, vertical: vertical);
      final bz = edgeBezierPoints(start, end, vertical: vertical);
      p0 = bz.p0;
      p1 = bz.p1;
      p2 = bz.p2;
      p3 = bz.p3;
    } else {
      p0 = Offset(a.x, a.y);
      p3 = Offset(b.x, b.y);
      final midX = (p0.dx + p3.dx) / 2;
      p1 = Offset(midX, p0.dy);
      p2 = Offset(midX, p3.dy);
    }

    // 采样 24 段三次贝塞尔曲线，计算点到折线段的最小距离
    Offset prev = p0;
    const steps = 24;
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      final mt = 1 - t;
      final cur = Offset(
        mt * mt * mt * p0.dx +
            3 * mt * mt * t * p1.dx +
            3 * mt * t * t * p2.dx +
            t * t * t * p3.dx,
        mt * mt * mt * p0.dy +
            3 * mt * mt * t * p1.dy +
            3 * mt * t * t * p2.dy +
            t * t * t * p3.dy,
      );
      final d = _distToSegment(worldPoint, prev, cur);
      if (d < bestDist) {
        bestDist = d;
        best = e;
      }
      prev = cur;
    }
  }
  return best;
}

/// 命中连线中点处的断开（✂️）小圆徽章。
GraphEdge? hitTestEdgeScissors(
  Offset worldPoint,
  List<GraphNode> nodes,
  List<GraphEdge> edges, {
  required Size nodeSize,
  required bool vertical,
  String? selectedNodeId,
  bool disconnectMode = false,
  double hitRadius = 18.0,
}) {
  final byId = {for (final n in nodes) n.id: n};
  GraphEdge? best;
  var bestDist = hitRadius;
  for (final e in edges) {
    final visible =
        disconnectMode ||
        (selectedNodeId != null &&
            (e.source == selectedNodeId || e.target == selectedNodeId));
    if (!visible) continue;
    final a = byId[e.source];
    final b = byId[e.target];
    if (a == null || b == null) continue;
    final bz = edgeBezierPoints(
      nodeOutPort(a, nodeSize, vertical: vertical),
      nodeInPort(b, nodeSize, vertical: vertical),
      vertical: vertical,
    );
    final d = (worldPoint - bz.mid).distance;
    if (d < bestDist) {
      bestDist = d;
      best = e;
    }
  }
  return best;
}

double _distToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lenSq == 0) return (p - a).distance;
  final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
      .clamp(0.0, 1.0);
  final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
  return (p - proj).distance;
}

/// 撤销 / 重做历史帧。
class GraphSnapshot {
  GraphSnapshot._(this.nodes, this.edges);

  final List<GraphNode> nodes;
  final List<GraphEdge> edges;

  /// 判断当前画布是否与快照完全一致，用于撤销/重做后重新计算未保存标记。
  bool sameAs(List<GraphNode> nodes, List<GraphEdge> edges) {
    if (nodes.length != this.nodes.length || edges.length != this.edges.length) {
      return false;
    }
    for (var i = 0; i < nodes.length; i++) {
      final a = this.nodes[i];
      final b = nodes[i];
      if (a.id != b.id || a.type != b.type) return false;
      if ((a.x - b.x).abs() > 0.01 || (a.y - b.y).abs() > 0.01) return false;
      if (jsonEncode(a.data.toJson()) != jsonEncode(b.data.toJson())) {
        return false;
      }
    }
    for (var i = 0; i < edges.length; i++) {
      final a = this.edges[i];
      final b = edges[i];
      if (a.id != b.id || a.source != b.source || a.target != b.target) {
        return false;
      }
    }
    return true;
  }

  factory GraphSnapshot.capture(
    List<GraphNode> nodes,
    List<GraphEdge> edges,
  ) => GraphSnapshot._(
    [for (final n in nodes) n.copyWith()],
    [
      for (final e in edges)
        GraphEdge(id: e.id, source: e.source, target: e.target),
    ],
  );

  List<GraphNode> cloneNodes() => [for (final n in nodes) n.copyWith()];

  List<GraphEdge> cloneEdges() => [
    for (final e in edges)
      GraphEdge(id: e.id, source: e.source, target: e.target),
  ];
}
