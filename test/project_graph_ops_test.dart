import 'dart:ui' show Offset, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:hostbox/core/models.dart';
import 'package:hostbox/core/project_graph_ops.dart';

void main() {
  group('project_graph_ops', () {
    test('enforces exact Web connection rules', () {
      expect(canConnectNodes('app', 'db'), isTrue);
      expect(canConnectNodes('app', 'volume'), isTrue);
      expect(canConnectNodes('db', 'volume'), isTrue);
      expect(canConnectNodes('domain', 'app'), isTrue);

      expect(canConnectNodes('db', 'app'), isFalse);
      expect(canConnectNodes('volume', 'app'), isFalse);
      expect(canConnectNodes('domain', 'db'), isFalse);
      expect(canConnectNodes('app', 'domain'), isFalse);
      expect(canConnectNodes('app', 'app'), isFalse);
    });

    test('normalizes domain hosts cleanly', () {
      expect(normalizeDomainHost('HTTPS://Example.COM:8443/path?a=1#b'), 'example.com');
      expect(normalizeDomainHost('user@blog.test.com.'), 'blog.test.com');
    });

    test('creates unique node names and connects domain -> app with auto port', () {
      final nodes = <GraphNode>[];
      final app1 = createCanvasNode(type: 'app', existing: nodes, x: 0, y: 0);
      nodes.add(app1);
      final app2 = createCanvasNode(type: 'app', existing: nodes, x: 100, y: 0);
      nodes.add(app2);
      final dom = createCanvasNode(type: 'domain', existing: nodes, x: -100, y: 0);
      nodes.add(dom);

      expect(app1.data.name, 'web');
      expect(app2.data.name, 'web-2');
      expect(dom.data.name, '');

      final edges = <GraphEdge>[];
      final res = connectCanvasNodes(
        nodes: nodes,
        edges: edges,
        sourceId: dom.id,
        targetId: app1.id,
      );
      expect(res.error, isNull);
      expect(res.edge, isNotNull);
      expect(res.autoDomainPort, 80);

      edges.add(res.edge!);
      // 同一域名不能再连第二个应用
      final res2 = connectCanvasNodes(
        nodes: nodes,
        edges: edges,
        sourceId: dom.id,
        targetId: app2.id,
      );
      expect(res2.edge, isNull);
      expect(res2.error, isNotNull);
    });

    test('validates domain nodes before save/deploy', () {
      final app = GraphNode(
        id: 'a1',
        type: 'app',
        x: 100,
        y: 0,
        data: const GraphNodeData(name: 'web'),
      );
      final dom = GraphNode(
        id: 'd1',
        type: 'domain',
        x: 0,
        y: 0,
        data: const GraphNodeData(name: ''),
      );
      expect(validateDomainNodes([app, dom], const []), contains('还没有连到应用'));
      final edge = GraphEdge(id: 'e1', source: 'd1', target: 'a1');
      // 已连线但暂未填域名的草稿节点允许保存
      expect(validateDomainNodes([app, dom], [edge]), isNull);
      dom.data = dom.data.copyWith(name: 'app.example.com');
      expect(validateDomainNodes([app, dom], [edge]), isNull);
    });

    test('hitTestEdge detects touches along bezier curves', () {
      final a = GraphNode(
        id: 'a',
        type: 'app',
        x: 0,
        y: 0,
        data: const GraphNodeData(name: 'web'),
      );
      final b = GraphNode(
        id: 'b',
        type: 'db',
        x: 200,
        y: 100,
        data: const GraphNodeData(name: 'mysql', engine: 'mysql'),
      );
      final edge = GraphEdge(id: 'e1', source: 'a', target: 'b');

      // 中点 (100, 50) 落在对称三次贝塞尔曲线上
      expect(hitTestEdge(const Offset(100, 50), [a, b], [edge])?.id, 'e1');
      expect(hitTestEdge(const Offset(100, 200), [a, b], [edge]), isNull);
    });

    test('GraphSnapshot isolates mutations for undo/redo', () {
      final n = GraphNode(
        id: 'n1',
        type: 'app',
        x: 10,
        y: 20,
        data: const GraphNodeData(name: 'web'),
      );
      final snap = GraphSnapshot.capture([n], const []);
      n.x = 500;
      n.data = n.data.copyWith(name: 'changed');

      final restored = snap.cloneNodes();
      expect(restored.single.x, 10);
      expect(restored.single.data.name, 'web');
    });

    test('connectCanvasNodesSmart auto-flips reverse valid drag', () {
      final dom = GraphNode(
        id: 'd1',
        type: 'domain',
        x: 0,
        y: -120,
        data: const GraphNodeData(name: 'blog.example.com'),
      );
      final app = GraphNode(
        id: 'a1',
        type: 'app',
        x: 0,
        y: 0,
        data: const GraphNodeData(
          name: 'web',
          image: 'nginx:alpine',
          ports: [GraphPort(private: 8080, public: 0)],
        ),
      );
      final vol = GraphNode(
        id: 'v1',
        type: 'volume',
        x: 0,
        y: 120,
        data: const GraphNodeData(name: 'data'),
      );

      // 从应用拖向域名，应自动纠正为 domain -> app 并推算端口
      final resDom = connectCanvasNodesSmart(
        nodes: [dom, app, vol],
        edges: const [],
        firstId: app.id,
        secondId: dom.id,
      );
      expect(resDom.error, isNull);
      expect(resDom.edge?.source, dom.id);
      expect(resDom.edge?.target, app.id);
      expect(resDom.autoDomainPort, 8080);

      // 从存储拖向应用，应自动纠正为 app -> volume
      final resVol = connectCanvasNodesSmart(
        nodes: [dom, app, vol],
        edges: const [],
        firstId: vol.id,
        secondId: app.id,
      );
      expect(resVol.error, isNull);
      expect(resVol.edge?.source, app.id);
      expect(resVol.edge?.target, vol.id);
    });

    test('port anchors, port-aware hitTestEdge and scissors badge hit', () {
      const nodeSize = Size(156, 66);
      final a = GraphNode(
        id: 'a',
        type: 'app',
        x: 0,
        y: 0,
        data: const GraphNodeData(name: 'web'),
      );
      final b = GraphNode(
        id: 'b',
        type: 'db',
        x: 0,
        y: 130,
        data: const GraphNodeData(name: 'mysql', engine: 'mysql'),
      );
      final edge = GraphEdge(id: 'e1', source: 'a', target: 'b');

      final outPort = nodeOutPort(a, nodeSize, vertical: true);
      final inPort = nodeInPort(b, nodeSize, vertical: true);
      expect(outPort, const Offset(0, 33));
      expect(inPort, const Offset(0, 97));
      expect(
        selectedPlusHandleCenter(a, nodeSize, vertical: true),
        const Offset(0, 55),
      );

      final bz = edgeBezierPoints(outPort, inPort, vertical: true);
      expect(bz.mid, const Offset(0, 65));

      expect(
        hitTestEdge(
          const Offset(2, 65),
          [a, b],
          [edge],
          nodeSize: nodeSize,
          vertical: true,
        )?.id,
        'e1',
      );
      expect(
        hitTestEdgeScissors(
          const Offset(4, 65),
          [a, b],
          [edge],
          nodeSize: nodeSize,
          vertical: true,
          selectedNodeId: 'a',
        )?.id,
        'e1',
      );
      // 非选中节点且非断开模式时不命中隐藏的剪刀徽章
      expect(
        hitTestEdgeScissors(
          const Offset(4, 65),
          [a, b],
          [edge],
          nodeSize: nodeSize,
          vertical: true,
          selectedNodeId: null,
        ),
        isNull,
      );
    });
  });

  group('GraphSnapshot.sameAs', () {
    test('撤销回初始状态后能与已保存快照一致', () {
      final a = GraphNode(
        id: 'a',
        type: 'app',
        x: 0,
        y: 0,
        data: const GraphNodeData(name: 'web'),
      );
      final b = GraphNode(
        id: 'b',
        type: 'db',
        x: 0,
        y: 130,
        data: const GraphNodeData(name: 'mysql', engine: 'mysql'),
      );
      final edge = GraphEdge(id: 'e1', source: 'a', target: 'b');
      final snap = GraphSnapshot.capture([a, b], [edge]);
      expect(
        snap.sameAs(
          [a.copyWith(), b.copyWith()],
          [GraphEdge(id: 'e1', source: 'a', target: 'b')],
        ),
        isTrue,
      );
      expect(snap.sameAs([a.copyWith(), b.copyWith()], []), isFalse);
      expect(snap.sameAs([a, b.copyWith(y: 140)], [edge]), isFalse);
      expect(
        snap.sameAs([a.copyWith(data: a.data.copyWith(name: 'api')), b], [edge]),
        isFalse,
      );
    });
  });
}
