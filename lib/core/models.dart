/// 和面板 `/api/v1` 对应的数据模型。字段名和后端 JSON 保持一致，缺字段时给安全的默认值。
library;

import 'dart:convert';

class ServerInfo {
  const ServerInfo({
    required this.name,
    required this.os,
    required this.arch,
    required this.cpuCores,
    required this.uptime,
    required this.docker,
    required this.dockerOk,
    required this.version,
    required this.domain,
    this.publicIp = '',
  });

  final String name;
  final String os;
  final String arch;
  final int cpuCores;
  final int uptime;
  final String docker;
  final bool dockerOk;
  final String version;
  final String domain;
  final String publicIp;

  factory ServerInfo.fromJson(Map<String, dynamic> j) => ServerInfo(
    name: _s(j['name']),
    os: _s(j['os']),
    arch: _s(j['arch']),
    cpuCores: _i(j['cpuCores']),
    uptime: _i(j['uptime']),
    docker: _s(j['docker']),
    dockerOk: j['dockerOk'] == true,
    version: _s(j['version']),
    domain: _s(j['domain']),
    publicIp: _s(j['publicIp']),
  );
}

class Usage {
  const Usage({
    required this.cpu,
    required this.mem,
    required this.memUsed,
    required this.memTotal,
    required this.disk,
    required this.diskUsed,
    required this.diskTotal,
    this.netRx = 0,
    this.netTx = 0,
    this.diskRead = 0,
    this.diskWrite = 0,
    this.load1 = 0,
    this.load5 = 0,
    this.load15 = 0,
  });

  final double cpu;
  final double mem;
  final int memUsed;
  final int memTotal;
  final double disk;
  final int diskUsed;
  final int diskTotal;

  /// 网络与磁盘 IO 速率（字节/秒），老后端没有这几个字段时按 0 处理。
  final double netRx;
  final double netTx;
  final double diskRead;
  final double diskWrite;

  /// 平均负载（1/5/15 分钟）。
  final double load1;
  final double load5;
  final double load15;

  factory Usage.fromJson(Map<String, dynamic> j) => Usage(
    cpu: _d(j['cpu']),
    mem: _d(j['mem']),
    memUsed: _i(j['memUsed']),
    memTotal: _i(j['memTotal']),
    disk: _d(j['disk']),
    diskUsed: _i(j['diskUsed']),
    diskTotal: _i(j['diskTotal']),
    netRx: _d(j['netRx']),
    netTx: _d(j['netTx']),
    diskRead: _d(j['diskRead']),
    diskWrite: _d(j['diskWrite']),
    load1: _d(j['load1']),
    load5: _d(j['load5']),
    load15: _d(j['load15']),
  );
}

class OverviewCounts {
  const OverviewCounts({
    required this.projects,
    required this.containers,
    required this.running,
    required this.domains,
    required this.images,
  });

  final int projects;
  final int containers;
  final int running;
  final int domains;
  final int images;

  factory OverviewCounts.fromJson(Map<String, dynamic> j) => OverviewCounts(
    projects: _i(j['projects']),
    containers: _i(j['containers']),
    running: _i(j['running']),
    domains: _i(j['domains']),
    images: _i(j['images']),
  );
}

class PortInfo {
  const PortInfo({
    required this.private,
    required this.public,
    required this.type,
  });

  final int private;
  final int public;
  final String type;

  factory PortInfo.fromJson(Map<String, dynamic> j) => PortInfo(
    private: _i(j['private']),
    public: _i(j['public']),
    type: _s(j['type']),
  );

  String get text => public > 0 ? '$public→$private' : '$private';
}

class ContainerInfo {
  const ContainerInfo({
    required this.id,
    required this.name,
    required this.image,
    required this.state,
    required this.status,
    required this.statusText,
    required this.ports,
    this.ip = '',
    this.projectName = '',
  });

  final String id;
  final String name;
  final String image;
  final String state;

  /// Docker 原文，例如 "Up 16 hours"，只在拿不到中文状态时兜底。
  final String status;

  /// 后端给的中文状态，例如「已运行 16 小时」。
  final String statusText;
  final List<PortInfo> ports;

  /// 容器在 Docker 网络里的地址。
  final String ip;

  /// 容器所属的项目名，不属于 HostBox 项目时为空。
  final String projectName;

  bool get running => state == 'running';
  bool get paused => state == 'paused';

  factory ContainerInfo.fromJson(Map<String, dynamic> j) => ContainerInfo(
    id: _s(j['id']),
    name: _s(j['name']),
    image: _s(j['image']),
    state: _s(j['state']),
    status: _s(j['status']),
    statusText: _s(j['statusText']),
    ip: _s(j['ip']),
    projectName: _s(j['projectName']),
    ports: (j['ports'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => PortInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class Overview {
  const Overview({
    required this.server,
    required this.counts,
    required this.usage,
    required this.containers,
  });

  final ServerInfo server;
  final OverviewCounts counts;
  final Usage usage;
  final List<ContainerInfo> containers;

  factory Overview.fromJson(Map<String, dynamic> j) => Overview(
    server: ServerInfo.fromJson(_m(j['server'])),
    counts: OverviewCounts.fromJson(_m(j['counts'])),
    usage: Usage.fromJson(_m(j['usage'])),
    containers: (j['containers'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ContainerInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class ServiceState {
  const ServiceState({
    required this.name,
    required this.type,
    required this.image,
    required this.state,
    required this.status,
    required this.statusText,
    this.health = '',
    this.exitCode,
    this.abnormal = false,
    this.containerId,
  });

  final String name;
  final String type;
  final String image;
  final String state;
  final String status;

  /// 后端给的中文状态，例如「已运行 16 小时」「未部署」。
  final String statusText;
  final String health;
  final int? exitCode;
  final bool abnormal;
  final String? containerId;

  bool get running => state == 'running';

  factory ServiceState.fromJson(Map<String, dynamic> j) => ServiceState(
    name: _s(j['name']),
    type: _s(j['type']),
    image: _s(j['image']),
    state: _s(j['state']),
    status: _s(j['status']),
    statusText: _s(j['statusText']),
    health: _s(j['health']),
    exitCode: j['exitCode'] is num ? (j['exitCode'] as num).toInt() : null,
    abnormal: j['abnormal'] == true,
    containerId: j['containerId'] == null ? null : _s(j['containerId']),
  );
}

class ProjectSummary {
  const ProjectSummary({
    required this.id,
    required this.name,
    required this.title,
    this.env = 'dev',
    this.desiredState = '',
    this.phase = '',
    this.statusText = '',
    this.statusReason = '',
    required this.createdAt,
    required this.updatedAt,
    required this.services,
    required this.running,
    required this.total,
    this.job,
    this.store,
  });

  final int id;
  final String name;
  final String title;

  /// 项目环境：dev（开发）/ test（测试）/ prod（生产）。
  final String env;
  final String desiredState;
  final String phase;
  final String statusText;
  final String statusReason;
  final String createdAt;
  final String updatedAt;
  final List<ServiceState> services;
  final int running;
  final int total;
  final Job? job;
  final StoreMeta? store;

  /// 统一项目阶段（优先使用后端 phase，老服务端降级推算）。
  String get effectivePhase {
    if (phase.isNotEmpty) return phase;
    if (job?.running == true) {
      return switch (job!.kind) {
        'upgrade' => 'upgrading',
        'restart' => 'restarting',
        'stop' => 'stopping',
        _ => 'deploying',
      };
    }
    if (total == 0) return 'draft';
    if (services.any((s) => s.abnormal || s.state == 'dead' || s.state == 'restarting')) {
      return 'error';
    }
    if (running == total) return 'running';
    if (running > 0) return 'degraded';
    if (services.any((s) => s.state.isNotEmpty) || desiredState == 'stopped') {
      return 'stopped';
    }
    return 'draft';
  }

  String get effectiveStatusText {
    if (statusText.isNotEmpty) return statusText;
    return switch (effectivePhase) {
      'deploying' => '部署中…',
      'upgrading' => '升级中…',
      'restarting' => '重启中…',
      'stopping' => '停止中…',
      'running' => '运行中',
      'degraded' => '$running/$total 运行中',
      'stopped' => '已停止',
      'failed' => '部署失败',
      'error' => '异常',
      _ => '未部署',
    };
  }

  bool get isBusyPhase => const {
    'deploying',
    'upgrading',
    'restarting',
    'stopping',
  }.contains(effectivePhase);

  bool get isErrorPhase => effectivePhase == 'error' || effectivePhase == 'failed';

  bool get isDegradedPhase => effectivePhase == 'degraded';

  factory ProjectSummary.fromJson(Map<String, dynamic> j) => ProjectSummary(
    id: _i(j['id']),
    name: _s(j['name']),
    title: _s(j['title']),
    env: _env(j['env']),
    desiredState: _s(j['desiredState']),
    phase: _s(j['phase']),
    statusText: _s(j['statusText']),
    statusReason: _s(j['statusReason']),
    createdAt: _s(j['createdAt']),
    updatedAt: _s(j['updatedAt']),
    services: (j['services'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ServiceState.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    running: _i(j['running']),
    total: _i(j['total']),
    job: j['job'] is Map
        ? Job.fromJson(Map<String, dynamic>.from(j['job'] as Map))
        : null,
    store: j['store'] is Map
        ? StoreMeta.fromJson(Map<String, dynamic>.from(j['store'] as Map))
        : null,
  );
}

class GraphPort {
  const GraphPort({required this.private, required this.public});

  final int private;
  final int public;

  factory GraphPort.fromJson(Map<String, dynamic> j) =>
      GraphPort(private: _i(j['private']), public: _i(j['public']));

  Map<String, dynamic> toJson() => {'private': private, 'public': public};
}

class GraphNodeData {
  const GraphNodeData({
    required this.name,
    this.image = '',
    this.git = '',
    this.build = '',
    this.engine = '',
    this.tag = '',
    this.mount = '',
    this.port = 0,
    this.ports = const [],
    this.env = const {},
  });

  final String name;
  final String image;
  final String git;
  final String build;
  final String engine;
  final String tag;
  final String mount;
  final int port;
  final List<GraphPort> ports;
  final Map<String, String> env;

  factory GraphNodeData.fromJson(Map<String, dynamic> j) => GraphNodeData(
    name: _s(j['name']),
    image: _s(j['image']),
    git: _s(j['git']),
    build: _s(j['build']),
    engine: _s(j['engine']),
    tag: _s(j['tag']),
    mount: _s(j['mount']),
    port: _i(j['port']),
    ports: (j['ports'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => GraphPort.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    env: Map<String, String>.from(j['env'] as Map? ?? const {}),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    if (image.isNotEmpty) 'image': image,
    if (git.isNotEmpty) 'git': git,
    if (build.isNotEmpty) 'build': build,
    if (engine.isNotEmpty) 'engine': engine,
    if (tag.isNotEmpty) 'tag': tag,
    if (mount.isNotEmpty) 'mount': mount,
    if (port > 0) 'port': port,
    if (ports.isNotEmpty) 'ports': ports.map((p) => p.toJson()).toList(),
    if (env.isNotEmpty) 'env': env,
  };

  GraphNodeData copyWith({
    String? name,
    String? image,
    String? git,
    String? build,
    String? engine,
    String? tag,
    String? mount,
    int? port,
    List<GraphPort>? ports,
    Map<String, String>? env,
  }) => GraphNodeData(
    name: name ?? this.name,
    image: image ?? this.image,
    git: git ?? this.git,
    build: build ?? this.build,
    engine: engine ?? this.engine,
    tag: tag ?? this.tag,
    mount: mount ?? this.mount,
    port: port ?? this.port,
    ports: ports ?? List<GraphPort>.from(this.ports),
    env: env ?? Map<String, String>.from(this.env),
  );
}

class GraphNode {
  GraphNode({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.data,
  });

  final String id;
  final String type;
  double x;
  double y;
  GraphNodeData data;

  GraphNode copyWith({
    String? id,
    String? type,
    double? x,
    double? y,
    GraphNodeData? data,
  }) => GraphNode(
    id: id ?? this.id,
    type: type ?? this.type,
    x: x ?? this.x,
    y: y ?? this.y,
    data: data ?? this.data.copyWith(),
  );

  factory GraphNode.fromJson(Map<String, dynamic> j) => GraphNode(
    id: _s(j['id']),
    type: _s(j['type']),
    x: _d(j['x']),
    y: _d(j['y']),
    data: GraphNodeData.fromJson(_m(j['data'])),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'x': x.round(),
    'y': y.round(),
    'data': data.toJson(),
  };
}

class GraphEdge {
  const GraphEdge({
    required this.id,
    required this.source,
    required this.target,
  });

  final String id;
  final String source;
  final String target;

  factory GraphEdge.fromJson(Map<String, dynamic> j) => GraphEdge(
    id: _s(j['id']),
    source: _s(j['source']),
    target: _s(j['target']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'source': source,
    'target': target,
  };
}

/// 通知的按类型统计：总数和未读数。
/// AI 助手的配置：Key 只在服务端保存，接口回显时永远是空串。
class AiConfig {
  AiConfig({
    this.apiKey = '',
    this.model = 'deepseek-flash',
    this.thinking = 'low',
    this.webSearch = true,
  });

  String apiKey;
  String model;
  String thinking; // none | low | high
  bool webSearch;

  factory AiConfig.fromJson(Map<String, dynamic> j) => AiConfig(
    apiKey: _s(j['apiKey']),
    model: _s(j['model']).isEmpty ? 'deepseek-flash' : _s(j['model']),
    thinking: _s(j['thinking']).isEmpty ? 'low' : _s(j['thinking']),
    webSearch: j['webSearch'] != false,
  );

  Map<String, dynamic> toJson() => {
    'apiKey': apiKey,
    'model': model,
    'thinking': thinking,
    'webSearch': webSearch,
  };
}

/// 面板子账号（团队协作里由管理员添加的账号）。
class MemberInfo {
  const MemberInfo({
    required this.username,
    required this.role,
    this.createdAt,
    this.lastLogin,
  });

  final String username;
  final String role;
  final DateTime? createdAt;
  final DateTime? lastLogin;

  bool get isAdmin => role == 'admin';

  factory MemberInfo.fromJson(Map<String, dynamic> j) => MemberInfo(
    username: _s(j['username']),
    role: _s(j['role']),
    createdAt: _maybeTime(j['createdAt']),
    lastLogin: _maybeTime(j['lastLogin']),
  );
}

/// 一条登录会话：账号正登录在哪台设备上。
class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.device,
    required this.ip,
    required this.current,
    this.createdAt,
    this.lastSeen,
    this.expiresAt,
  });

  final String id;

  /// 后端按 User-Agent 翻好的名字，例如「HostBox App · iOS」「Chrome · macOS」。
  final String device;
  final String ip;

  /// 是不是当前这台设备（是的话不能在列表里踢掉自己）。
  final bool current;
  final DateTime? createdAt;
  final DateTime? lastSeen;
  final DateTime? expiresAt;

  factory DeviceSession.fromJson(Map<String, dynamic> j) => DeviceSession(
    id: _s(j['id']),
    device: _s(j['device']),
    ip: _s(j['ip']),
    current: j['current'] == true,
    createdAt: _maybeTime(j['createdAt']),
    lastSeen: _maybeTime(j['lastSeen']),
    expiresAt: _maybeTime(j['expiresAt']),
  );
}

class NotificationCount {
  const NotificationCount({this.total = 0, this.unread = 0});

  final int total;
  final int unread;
}

class NotificationCounts {
  const NotificationCounts({
    this.all = const NotificationCount(),
    this.byKind = const {},
  });

  final NotificationCount all;
  final Map<String, NotificationCount> byKind;

  NotificationCount of(String kind) =>
      kind.isEmpty ? all : byKind[kind] ?? const NotificationCount();

  factory NotificationCounts.fromJson(Map<String, dynamic> j) {
    final byKind = <String, NotificationCount>{};
    final raw = j['byKind'];
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is Map) {
          byKind['$k'] = NotificationCount(
            total: _i(v['total']),
            unread: _i(v['unread']),
          );
        }
      });
    }
    final all = j['all'];
    return NotificationCounts(
      all: all is Map
          ? NotificationCount(total: _i(all['total']), unread: _i(all['unread']))
          : const NotificationCount(),
      byKind: byKind,
    );
  }
}

class NotificationInfo {
  const NotificationInfo({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
  });

  final int id;
  final String kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  factory NotificationInfo.fromJson(Map<String, dynamic> j) => NotificationInfo(
    id: _i(j['id']),
    kind: _s(j['kind']),
    title: _s(j['title']),
    body: _s(j['body']),
    createdAt:
        DateTime.tryParse(_s(j['createdAt'])) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    read: j['read'] == true,
  );
}

/// 一个域名在选定区间里的访问汇总。
class HostTraffic {
  const HostTraffic({
    required this.host,
    required this.hits,
    required this.err4,
    required this.err5,
    required this.bytes,
    required this.avgMs,
  });

  final String host;
  final int hits;
  final int err4;
  final int err5;
  final int bytes;
  final int avgMs;

  int get errors => err4 + err5;

  factory HostTraffic.fromJson(Map<String, dynamic> j) => HostTraffic(
    host: _s(j['host']),
    hits: _i(j['hits']),
    err4: _i(j['err4']),
    err5: _i(j['err5']),
    bytes: _i(j['bytes']),
    avgMs: _i(j['avgMs']),
  );
}

/// 网关的一条访问日志（最近 5 分钟内）。
class AccessLine {
  const AccessLine({
    required this.t,
    required this.host,
    required this.method,
    required this.uri,
    required this.status,
    required this.ms,
    required this.ip,
    required this.bytes,
  });

  final int t;
  final String host;
  final String method;
  final String uri;
  final int status;
  final int ms;
  final String ip;
  final int bytes;

  factory AccessLine.fromJson(Map<String, dynamic> j) => AccessLine(
    t: _i(j['t']),
    host: _s(j['host']),
    method: _s(j['method']),
    uri: _s(j['uri']),
    status: _i(j['status']),
    ms: _i(j['ms']),
    ip: _s(j['ip']),
    bytes: _i(j['bytes']),
  );
}

class DomainInfo {
  const DomainInfo({
    required this.id,
    required this.host,
    required this.projectId,
    required this.projectName,
    required this.projectTitle,
    required this.service,
    required this.port,
    required this.running,
    required this.cert,
    required this.expiresInDays,
    required this.url,
  });

  final int id;
  final String host;
  final int projectId;
  final String projectName;
  final String projectTitle;
  final String service;
  final int port;
  final bool running;
  final String cert;
  final int expiresInDays;
  final String url;

  factory DomainInfo.fromJson(Map<String, dynamic> j) => DomainInfo(
    id: _i(j['id']),
    host: _s(j['host']),
    projectId: _i(j['projectId']),
    projectName: _s(j['projectName']),
    projectTitle: _s(j['projectTitle']),
    service: _s(j['service']),
    port: _i(j['port']),
    running: j['running'] == true,
    cert: _s(j['cert']),
    expiresInDays: _i(j['expiresInDays']),
    url: _s(j['url']),
  );
}

class Job {
  const Job({
    required this.id,
    required this.kind,
    required this.projectId,
    required this.status,
    required this.lines,
    required this.startedAt,
    this.error,
    this.endedAt,
  });

  final String id;
  final String kind;
  final int projectId;
  final String status;
  final List<String> lines;
  final String? error;
  final String startedAt;
  final String? endedAt;

  bool get running => status == 'running';
  bool get succeeded => status == 'ok' || status == 'success';
  bool get failed => status == 'error';

  String get kindLabel => switch (kind) {
    'deploy' => '部署',
    'upgrade' => '升级',
    'restart' => '重启',
    'stop' => '停止',
    _ => '操作',
  };

  factory Job.fromJson(Map<String, dynamic> j) => Job(
    id: _s(j['id']),
    kind: _s(j['kind']),
    projectId: _i(j['projectId']),
    status: _s(j['status']),
    lines: (j['lines'] as List? ?? const []).map((e) => '$e').toList(),
    error: j['error'] == null ? null : _s(j['error']),
    startedAt: _s(j['startedAt']),
    endedAt: j['endedAt'] == null ? null : _s(j['endedAt']),
  );
}

class ProjectDetail {
  const ProjectDetail({
    required this.id,
    required this.name,
    required this.title,
    this.phase = '',
    this.statusText = '',
    this.statusReason = '',
    required this.nodes,
    required this.edges,
    required this.services,
    required this.compose,
    required this.domains,
    this.job,
    this.store,
  });

  final int id;
  final String name;
  final String title;
  final String phase;
  final String statusText;
  final String statusReason;
  final List<GraphNode> nodes;
  final List<GraphEdge> edges;
  final List<ServiceState> services;
  final String compose;
  final List<DomainInfo> domains;
  final Job? job;
  final StoreMeta? store;

  factory ProjectDetail.fromJson(Map<String, dynamic> j) {
    final project = _m(j['project']);
    final graph = _m(j['graph']);
    return ProjectDetail(
      id: _i(project['id']),
      name: _s(project['name']),
      title: _s(project['title']),
      phase: _s(j['phase']),
      statusText: _s(j['statusText']),
      statusReason: _s(j['statusReason']),
      nodes: (graph['nodes'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => GraphNode.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      edges: (graph['edges'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => GraphEdge.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      services: (j['services'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => ServiceState.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      compose: _s(j['compose']),
      domains: (j['domains'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => DomainInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      job: j['job'] == null ? null : Job.fromJson(_m(j['job'])),
      store: j['store'] is Map
          ? StoreMeta.fromJson(Map<String, dynamic>.from(j['store'] as Map))
          : null,
    );
  }

  Map<String, dynamic> graphJson() => {
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
  };
}

/// 项目部署历史记录，支持一键回滚。
class DeployRecord {
  const DeployRecord({
    required this.id,
    required this.projectId,
    required this.status,
    required this.message,
    required this.actor,
    required this.createdAt,
  });

  final int id;
  final int projectId;
  final String status;
  final String message;
  final String actor;
  final String createdAt;

  bool get succeeded => status == 'ok' || status == 'success';
  bool get failed => status == 'error';

  factory DeployRecord.fromJson(Map<String, dynamic> j) => DeployRecord(
    id: _i(j['id']),
    projectId: _i(j['projectId']),
    status: _s(j['status']),
    message: _s(j['message']),
    actor: _s(j['actor']),
    createdAt: _s(j['createdAt']),
  );
}

class SeriesPoint {
  const SeriesPoint({
    required this.t,
    required this.cpu,
    required this.mem,
    this.disk = 0,
    this.netRx = 0,
    this.netTx = 0,
    this.diskRead = 0,
    this.diskWrite = 0,
    this.load1 = 0,
    this.load5 = 0,
    this.load15 = 0,
  });

  final int t;
  final double cpu;
  final double mem;
  final double disk;

  /// 网络与磁盘 IO 速率（字节/秒）。
  final double netRx;
  final double netTx;
  final double diskRead;
  final double diskWrite;
  final double load1;
  final double load5;
  final double load15;

  factory SeriesPoint.fromJson(Map<String, dynamic> j) => SeriesPoint(
    t: _i(j['t']),
    cpu: _d(j['cpu']),
    mem: _d(j['mem']),
    disk: _d(j['disk']),
    netRx: _d(j['netRx']),
    netTx: _d(j['netTx']),
    diskRead: _d(j['diskRead']),
    diskWrite: _d(j['diskWrite']),
    load1: _d(j['load1']),
    load5: _d(j['load5']),
    load15: _d(j['load15']),
  );
}

/// 容器列表的实时占用，来自 `/containers/stats`。
/// 镜像列表的一项。悬空镜像没有 tag，是重新构建后留下的旧层。
class DockerImage {
  const DockerImage({
    required this.id,
    required this.tags,
    required this.created,
    required this.size,
    required this.dangling,
    required this.inUse,
  });

  final String id;
  final List<String> tags;
  final int created;
  final int size;
  final bool dangling;
  final bool inUse;

  /// 界面上显示的主标题：有 tag 用 tag，悬空镜像给一句话。
  String get title => tags.isEmpty ? '悬空镜像' : tags.first;

  factory DockerImage.fromJson(Map<String, dynamic> j) => DockerImage(
    id: _s(j['id']),
    tags: (j['tags'] as List? ?? const [])
        .map((e) => '$e')
        .where((e) => e.isNotEmpty)
        .toList(),
    created: _i(j['created']),
    size: _i(j['size']),
    dangling: j['dangling'] == true,
    inUse: j['inUse'] == true,
  );
}

class ContainerStat {
  const ContainerStat({
    required this.id,
    required this.cpu,
    required this.mem,
    required this.memLimit,
    required this.netRx,
    required this.netTx,
  });

  final String id;
  final double cpu;
  final int mem;
  final int memLimit;
  final double netRx;
  final double netTx;

  factory ContainerStat.fromJson(Map<String, dynamic> j) => ContainerStat(
    id: _s(j['id']),
    cpu: _d(j['cpu']),
    mem: _i(j['mem']),
    memLimit: _i(j['memLimit']),
    netRx: _d(j['netRx']),
    netTx: _d(j['netTx']),
  );
}

class MonitorSeries {
  const MonitorSeries({
    required this.host,
    required this.containers,
    this.step = 5,
  });

  final List<SeriesPoint> host;
  final Map<String, List<SeriesPoint>> containers;

  /// 相邻两点的间隔（秒）：1 小时是 5 秒，24 小时是 1 分钟，7 天是 15 分钟。
  final int step;

  factory MonitorSeries.fromJson(Map<String, dynamic> j) {
    final containers = <String, List<SeriesPoint>>{};
    final raw = j['containers'] as Map? ?? const {};
    raw.forEach((k, v) {
      containers['$k'] = (v as List? ?? const [])
          .whereType<Map>()
          .map((e) => SeriesPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    });
    return MonitorSeries(
      step: _i(j['step']) > 0 ? _i(j['step']) : 5,
      host: (j['host'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SeriesPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      containers: containers,
    );
  }
}

/// AI 助手里的一段对话。
class AiChat {
  const AiChat({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AiChat.fromJson(Map<String, dynamic> j) => AiChat(
    id: _s(j['id']),
    title: _s(j['title']),
    createdAt: _unix(j['createdAt']),
    updatedAt: _unix(j['updatedAt']),
  );
}

/// 一段对话的完整内容，按轮次存放原始 item。
class AiChatDetail {
  const AiChatDetail({required this.chat, required this.turns});

  final AiChat chat;
  final List<List<Map<String, dynamic>>> turns;

  factory AiChatDetail.fromJson(Map<String, dynamic> j) => AiChatDetail(
    chat: AiChat.fromJson(j),
    turns: (j['turns'] as List? ?? const [])
        .map(
          (t) => (t as List? ?? const [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
        )
        .toList(),
  );
}

/// 等待用户确认的操作。
class AiPending {
  const AiPending({
    required this.id,
    required this.chatId,
    required this.name,
    required this.title,
    required this.detail,
  });

  final String id;
  final String chatId;
  final String name;
  final String title;
  final String detail;

  factory AiPending.fromJson(Map<String, dynamic> j) => AiPending(
    id: _s(j['id']),
    chatId: _s(j['chatId']),
    name: _s(j['name']),
    title: _s(j['title']),
    detail: _s(j['detail']),
  );
}

/// 本轮 token 用量。
class AiUsage {
  const AiUsage({
    required this.input,
    required this.output,
    required this.reasoning,
    required this.total,
  });

  final int input;
  final int output;
  final int reasoning;
  final int total;

  factory AiUsage.fromJson(Map<String, dynamic> j) => AiUsage(
    input: _i(j['inputTokens']),
    output: _i(j['outputTokens']),
    reasoning: _i(j['reasoningTokens']),
    total: _i(j['totalTokens']),
  );
}

/// 对话流里的一个可展示块。
sealed class AiBlock {
  const AiBlock();

  /// 从服务端落库的原始 item 整理成可展示的块。
  static List<AiBlock> fromItems(List<Map<String, dynamic>> items) {
    final blocks = <AiBlock>[];
    for (final it in items) {
      switch (_s(it['type']) == '' ? 'message' : _s(it['type'])) {
        case 'message':
          final text = _contentText(it['content']);
          if (text.trim().isEmpty) break;
          blocks.add(
            it['role'] == 'user' ? AiUserBlock(text) : AiBotBlock(text),
          );
          break;
        case 'reasoning':
          final text = _contentText(it['content']);
          if (text.trim().isNotEmpty) blocks.add(AiThinkBlock(text));
          break;
        case 'function_call':
          final args = it['arguments'];
          Map<String, dynamic>? parsed;
          if (args is String) {
            try {
              parsed = Map<String, dynamic>.from(jsonDecode(args) as Map);
            } catch (_) {
              parsed = null;
            }
          } else if (args is Map) {
            parsed = Map<String, dynamic>.from(args);
          }
          blocks.add(
            AiCallBlock(
              callId: _s(it['call_id']),
              name: _s(it['name']),
              args: parsed ?? const {},
            ),
          );
          break;
        case 'function_call_output':
          final result = _s(it['output']);
          for (var i = blocks.length - 1; i >= 0; i--) {
            final b = blocks[i];
            if (b is AiCallBlock && b.callId == it['call_id']) {
              blocks[i] = b.copyWith(result: result);
              break;
            }
          }
          break;
      }
    }
    return blocks;
  }
}

class AiUserBlock extends AiBlock {
  const AiUserBlock(this.text);
  final String text;
}

class AiBotBlock extends AiBlock {
  const AiBotBlock(this.text, {this.live = false});
  final String text;

  /// 还在流式输出中。
  final bool live;

  AiBotBlock copyWith({String? text, bool? live}) =>
      AiBotBlock(text ?? this.text, live: live ?? this.live);
}

class AiThinkBlock extends AiBlock {
  const AiThinkBlock(this.text, {this.live = false});
  final String text;
  final bool live;

  AiThinkBlock copyWith({String? text, bool? live}) =>
      AiThinkBlock(text ?? this.text, live: live ?? this.live);
}

class AiCallBlock extends AiBlock {
  const AiCallBlock({
    required this.callId,
    required this.name,
    required this.args,
    this.result,
  });

  final String callId;
  final String name;
  final Map<String, dynamic> args;

  /// 工具结果；为 null 表示还在执行。
  final String? result;

  bool get failed => (result ?? '').startsWith('工具执行失败');

  AiCallBlock copyWith({String? result}) => AiCallBlock(
    callId: callId,
    name: name,
    args: args,
    result: result ?? this.result,
  );
}

String _contentText(dynamic content) {
  // 用户消息的 content 是纯字符串；模型输出的 content 是 [{type, text}] 数组。
  if (content is String) return content;
  if (content is! List) return '';
  return content.whereType<Map>().map((c) => _s(c['text'])).join();
}

DateTime _unix(dynamic v) {
  if (v is! num) return DateTime.fromMillisecondsSinceEpoch(0);
  // 后端存的是秒；兼容毫秒。
  final n = v.toInt();
  return n > 100000000000
      ? DateTime.fromMillisecondsSinceEpoch(n)
      : DateTime.fromMillisecondsSinceEpoch(n * 1000);
}

String _s(dynamic v) => v == null ? '' : '$v';

/// RFC3339 字符串转本地时间，空值或解析失败返回 null。
DateTime? _maybeTime(dynamic v) {
  if (v == null) return null;
  final s = '$v';
  if (s.isEmpty) return null;
  return DateTime.tryParse(s)?.toLocal();
}

/// 环境只认 dev / test / prod，其余（含老数据空值）按开发处理。
String _env(dynamic v) {
  final e = _s(v);
  return e == 'test' || e == 'prod' ? e : 'dev';
}

/// 环境的显示名，列表、详情、筛选器共用。
String envLabel(String env) => switch (env) {
  'test' => '测试',
  'prod' => '生产',
  _ => '开发',
};
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

/// Docker 守护进程配置（/etc/docker/daemon.json 的可编辑部分）。
class DockerConf {
  const DockerConf({
    this.path = '',
    this.exists = false,
    this.raw = '',
    this.mirrors = const [],
    this.logMaxSize = '',
    this.logMaxFile = '',
    this.dataRoot = '',
    this.dockerOk = false,
    this.dockerVersion = '',
    this.writable = false,
  });

  final String path;
  final bool exists;
  final String raw;
  final List<String> mirrors;
  final String logMaxSize;
  final String logMaxFile;
  final String dataRoot;
  final bool dockerOk;
  final String dockerVersion;
  final bool writable;

  factory DockerConf.fromJson(Map<String, dynamic> j) => DockerConf(
    path: _s(j['path']),
    exists: j['exists'] == true,
    raw: _s(j['raw']),
    mirrors: (j['mirrors'] as List? ?? const []).map(_s).toList(),
    logMaxSize: _s(j['logMaxSize']),
    logMaxFile: _s(j['logMaxFile']),
    dataRoot: _s(j['dataRoot']),
    dockerOk: j['dockerOk'] == true,
    dockerVersion: _s(j['dockerVersion']),
    writable: j['writable'] == true,
  );
}

/// 邮件通知配置；密码和平台代发令牌只写不读。
class EmailConf {
  const EmailConf({
    this.enabled = false,
    this.mode = 'smtp',
    this.platformUrl = 'https://hostbox.virtheart.com',
    this.platformToken = '',
    this.host = '',
    this.port = 465,
    this.username = '',
    this.password = '',
    this.fromName = '通知邮箱',
    this.fromAddr = '',
    this.ssl = true,
    this.recipient = '',
  });

  final bool enabled;
  final String mode;
  final String platformUrl;
  final String platformToken;
  final String host;
  final int port;
  final String username;
  final String password;
  final String fromName;
  final String fromAddr;
  final bool ssl;
  final String recipient;

  EmailConf copyWith({
    bool? enabled,
    String? mode,
    String? platformUrl,
    String? platformToken,
    String? host,
    int? port,
    String? username,
    String? password,
    String? fromName,
    String? fromAddr,
    bool? ssl,
    String? recipient,
  }) => EmailConf(
    enabled: enabled ?? this.enabled,
    mode: mode ?? this.mode,
    platformUrl: platformUrl ?? this.platformUrl,
    platformToken: platformToken ?? this.platformToken,
    host: host ?? this.host,
    port: port ?? this.port,
    username: username ?? this.username,
    password: password ?? this.password,
    fromName: fromName ?? this.fromName,
    fromAddr: fromAddr ?? this.fromAddr,
    ssl: ssl ?? this.ssl,
    recipient: recipient ?? this.recipient,
  );

  factory EmailConf.fromJson(Map<String, dynamic> j) => EmailConf(
    enabled: j['enabled'] == true,
    mode: _s(j['mode']) == 'platform' ? 'platform' : 'smtp',
    platformUrl: _s(j['platformUrl']).isEmpty
        ? 'https://hostbox.virtheart.com'
        : _s(j['platformUrl']),
    platformToken: '',
    host: _s(j['host']),
    port: _i(j['port']) == 0 ? 465 : _i(j['port']),
    username: _s(j['username']),
    password: '',
    fromName: _s(j['fromName']),
    fromAddr: _s(j['fromAddr']),
    ssl: j['ssl'] == true,
    recipient: _s(j['recipient']),
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'mode': mode,
    'platformUrl': platformUrl,
    if (platformToken.isNotEmpty) 'platformToken': platformToken,
    'host': host,
    'port': port,
    'username': username,
    if (password.isNotEmpty) 'password': password,
    'fromName': fromName,
    'fromAddr': fromAddr,
    'ssl': ssl,
    'recipient': recipient,
  };
}

/// 告警规则：阈值是百分比，0 表示这一项不管。
class AlertConf {
  const AlertConf({
    this.enabled = true,
    this.cpu = 90,
    this.mem = 90,
    this.disk = 85,
    this.inApp = true,
    this.email = false,
    this.webhook = false,
    this.webhookUrl = '',
    this.cooldownMin = 30,
  });

  final bool enabled;
  final double cpu;
  final double mem;
  final double disk;
  final bool inApp;
  final bool email;
  final bool webhook;
  final String webhookUrl;
  final int cooldownMin;

  AlertConf copyWith({
    bool? enabled,
    double? cpu,
    double? mem,
    double? disk,
    bool? inApp,
    bool? email,
    bool? webhook,
    String? webhookUrl,
    int? cooldownMin,
  }) => AlertConf(
    enabled: enabled ?? this.enabled,
    cpu: cpu ?? this.cpu,
    mem: mem ?? this.mem,
    disk: disk ?? this.disk,
    inApp: inApp ?? this.inApp,
    email: email ?? this.email,
    webhook: webhook ?? this.webhook,
    webhookUrl: webhookUrl ?? this.webhookUrl,
    cooldownMin: cooldownMin ?? this.cooldownMin,
  );

  factory AlertConf.fromJson(Map<String, dynamic> j) {
    final ch = _m(j['channels']);
    return AlertConf(
      enabled: j['enabled'] != false,
      cpu: _d(j['cpu']),
      mem: _d(j['mem']),
      disk: _d(j['disk']),
      inApp: ch['inApp'] == true,
      email: ch['email'] == true,
      webhook: ch['webhook'] == true,
      webhookUrl: _s(j['webhook']),
      cooldownMin: _i(j['cooldownMin']) == 0 ? 30 : _i(j['cooldownMin']),
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'cpu': cpu,
    'mem': mem,
    'disk': disk,
    'channels': {'inApp': inApp, 'email': email, 'webhook': webhook},
    'webhook': webhookUrl,
    'cooldownMin': cooldownMin,
  };
}

/// 某个指标的实时值，用来在设置页直接把当前负载和阈值摆在一起。
/// 一段超阈时段：告警历史里的一行（指标 + 起止 + 峰值 + 持续多久）。
class AlertWindow {
  const AlertWindow({
    required this.metric,
    required this.label,
    required this.from,
    required this.to,
    required this.peak,
    required this.minutes,
    required this.ongoing,
    required this.threshold,
  });

  final String metric;
  final String label;
  final int from;
  final int to;
  final double peak;
  final int minutes;
  final bool ongoing;
  final double threshold;

  factory AlertWindow.fromJson(Map<String, dynamic> j) => AlertWindow(
    metric: _s(j['metric']),
    label: _s(j['label']),
    from: _i(j['from']),
    to: _i(j['to']),
    peak: _d(j['peak']),
    minutes: _i(j['minutes']),
    ongoing: j['ongoing'] == true,
    threshold: _d(j['threshold']),
  );
}

class AlertLive {
  const AlertLive({
    this.value = 0,
    this.firing = false,
    this.breaching = false,
    this.lastFired = 0,
  });

  final double value;
  final bool firing;
  final bool breaching;
  final int lastFired;

  factory AlertLive.fromJson(Map<String, dynamic> j) => AlertLive(
    value: _d(j['value']),
    firing: j['firing'] == true,
    breaching: j['breaching'] == true,
    lastFired: _i(j['lastFired']),
  );
}

/// 项目目录里的一个条目（目录或文件）。
class ProjectFile {
  const ProjectFile({
    required this.name,
    required this.isDir,
    required this.size,
    this.modTime,
  });

  final String name;
  final bool isDir;
  final int size;
  final DateTime? modTime;

  factory ProjectFile.fromJson(Map<String, dynamic> j) => ProjectFile(
    name: '${j['name']}',
    isDir: j['isDir'] == true,
    size: (j['size'] as num?)?.toInt() ?? 0,
    modTime: DateTime.tryParse('${j['modTime']}')?.toLocal(),
  );
}

/// 一条操作记录：谁在什么时候做了什么。
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.actor,
    required this.action,
    required this.target,
    required this.detail,
    this.createdAt,
  });

  final int id;
  final String actor;
  final String action;
  final String target;
  final String detail;
  final DateTime? createdAt;

  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
    id: (j['id'] as num?)?.toInt() ?? 0,
    actor: '${j['actor'] ?? ''}',
    action: '${j['action'] ?? ''}',
    target: '${j['target'] ?? ''}',
    detail: '${j['detail'] ?? ''}',
    createdAt: DateTime.tryParse('${j['createdAt']}')?.toLocal(),
  );
}

bool isNewerSemver(String latest, String current) {
  List<int>? parse(String raw, List<String> preOut) {
    var s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    if (s.isEmpty || s.toLowerCase() == 'dev') return null;
    final dash = s.indexOf('-');
    var pre = '';
    if (dash >= 0) {
      pre = s.substring(dash + 1);
      s = s.substring(0, dash);
    }
    preOut
      ..clear()
      ..add(pre);
    final parts = s.split('.');
    if (parts.isEmpty || parts.length > 3) return null;
    final nums = <int>[0, 0, 0];
    for (var i = 0; i < 3; i++) {
      if (i < parts.length) {
        final n = int.tryParse(parts[i]);
        if (n == null || n < 0) return null;
        nums[i] = n;
      }
    }
    return nums;
  }

  final lPre = <String>[];
  final cPre = <String>[];
  final l = parse(latest, lPre);
  final c = parse(current, cPre);
  if (l == null || c == null) return false;
  for (var i = 0; i < 3; i++) {
    if (l[i] != c[i]) return l[i] > c[i];
  }
  return cPre.first.isNotEmpty && lPre.first.isEmpty;
}

/// 「检查更新」的结果：支持默认官方源、自定义源以及在线自升级状态。
class UpdateInfo {
  const UpdateInfo({
    required this.configured,
    required this.current,
    required this.latest,
    required this.notes,
    required this.url,
    required this.available,
    this.usingDefault = false,
    this.manifest = '',
    this.sha256 = '',
    this.size = 0,
    this.arch = '',
    this.canUpgrade = false,
    this.fromPlatformFallback = false,
  });

  final bool configured;
  final bool usingDefault;
  final String manifest;
  final String current;
  final String latest;
  final String notes;
  final String url;
  final String sha256;
  final int size;
  final String arch;
  final bool available;
  final bool canUpgrade;
  final bool fromPlatformFallback;

  factory UpdateInfo.fromJson(Map<String, dynamic> j) => UpdateInfo(
    configured: j['configured'] == true,
    usingDefault: j['usingDefault'] == true,
    manifest: '${j['manifest'] ?? ''}',
    current: '${j['current'] ?? ''}',
    latest: '${j['latest'] ?? ''}',
    notes: '${j['notes'] ?? ''}',
    url: '${j['url'] ?? ''}',
    sha256: '${j['sha256'] ?? ''}',
    size: (j['size'] as num?)?.toInt() ?? 0,
    arch: '${j['arch'] ?? ''}',
    available: j['available'] == true,
    canUpgrade: j['canUpgrade'] == true,
  );
}


/// 远程安装任务里的一步。
class ProvisionStep {
  const ProvisionStep({
    required this.key,
    required this.label,
    required this.status,
    this.detail = '',
  });

  final String key;
  final String label;

  /// pending / running / done / skipped / warn / failed
  final String status;
  final String detail;

  bool get isRunning => status == 'running';
  bool get isDone => status == 'done' || status == 'skipped';
  bool get isWarn => status == 'warn';
  bool get isFailed => status == 'failed';

  factory ProvisionStep.fromJson(Map<String, dynamic> j) => ProvisionStep(
    key: '${j['key'] ?? ''}',
    label: '${j['label'] ?? ''}',
    status: '${j['status'] ?? 'pending'}',
    detail: '${j['detail'] ?? ''}',
  );
}

/// 在另一台服务器上装 HostBox 的进度快照。
class ProvisionJob {
  const ProvisionJob({
    required this.id,
    required this.host,
    required this.panelPort,
    required this.adminUser,
    required this.status,
    required this.steps,
    required this.log,
    required this.reachable,
    this.baseUrl = '',
    this.message = '',
    this.fingerprint = '',
    this.mirrorMode = 'auto',
    this.mirror = '',
    this.region = '',
  });

  final String id;
  final String host;
  final int panelPort;
  final String adminUser;

  /// running / done / failed
  final String status;
  final List<ProvisionStep> steps;
  final String log;
  final bool reachable;
  final String baseUrl;
  final String message;
  final String fingerprint;

  /// auto / cn / global，用户选的 Docker 源策略。
  final String mirrorMode;

  /// 实际用的源：cn 或 global。
  final String mirror;

  /// 识别到的地区代码，例如 CN、US；GLOBAL 表示只验证了官方源可达。
  final String region;

  bool get isDone => status == 'done';
  bool get isFailed => status == 'failed';
  bool get isRunning => status == 'running';

  factory ProvisionJob.fromJson(Map<String, dynamic> j) => ProvisionJob(
    id: '${j['id'] ?? ''}',
    host: '${j['host'] ?? ''}',
    panelPort: (j['panelPort'] as num?)?.toInt() ?? 7170,
    adminUser: '${j['adminUser'] ?? 'admin'}',
    status: '${j['status'] ?? 'running'}',
    steps: (j['steps'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ProvisionStep.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    log: '${j['log'] ?? ''}',
    reachable: j['reachable'] == true,
    baseUrl: '${j['baseUrl'] ?? ''}',
    message: '${j['message'] ?? ''}',
    fingerprint: '${j['fingerprint'] ?? ''}',
    mirrorMode: '${j['mirrorMode'] ?? 'auto'}',
    mirror: '${j['mirror'] ?? ''}',
    region: '${j['region'] ?? ''}',
  );
}

class StoreAppParam {
  const StoreAppParam({
    required this.key,
    required this.label,
    required this.type,
    required this.defaultValue,
    this.required = false,
    this.hint = '',
  });

  final String key;
  final String label;
  final String type;
  final String defaultValue;
  final bool required;
  final String hint;

  factory StoreAppParam.fromJson(Map<String, dynamic> j) => StoreAppParam(
    key: _s(j['key']),
    label: _s(j['label']),
    type: _s(j['type']).isEmpty ? 'text' : _s(j['type']),
    defaultValue: _s(j['defaultValue']),
    required: j['required'] == true,
    hint: _s(j['hint']),
  );
}

class StoreAppComponent {
  const StoreAppComponent({
    required this.key,
    required this.name,
    required this.service,
    required this.imageRepo,
    this.defaultVersion = '',
    this.versions = const [],
  });

  final String key;
  final String name;
  final String service;
  final String imageRepo;
  final String defaultVersion;
  final List<String> versions;

  factory StoreAppComponent.fromJson(Map<String, dynamic> j) =>
      StoreAppComponent(
        key: _s(j['key']),
        name: _s(j['name']),
        service: _s(j['service']),
        imageRepo: _s(j['imageRepo']),
        defaultVersion: _s(j['defaultVersion']),
        versions: (j['versions'] as List? ?? const []).map((e) => '$e').toList(),
      );
}

class StoreAppTemplate {
  const StoreAppTemplate({
    required this.id,
    required this.name,
    required this.tagline,
    required this.description,
    required this.category,
    required this.tags,
    required this.icon,
    this.iconUrl = '',
    required this.color,
    required this.version,
    this.website = '',
    this.featured = false,
    this.enabled = true,
    this.installs = 0,
    this.components = const [],
    required this.params,
    required this.compose,
    this.versions = const [],
    this.updatedAt = '',
  });

  final String id;
  final String name;
  final String tagline;
  final String description;
  final String category;
  final List<String> tags;
  final String icon;
  final String iconUrl;
  final String color;
  final String version;
  final String website;
  final bool featured;
  final bool enabled;
  final int installs;
  final List<StoreAppComponent> components;
  final List<StoreAppParam> params;
  final String compose;
  final List<StoreAppVersion> versions;
  final String updatedAt;

  factory StoreAppTemplate.fromJson(Map<String, dynamic> j) => StoreAppTemplate(
    id: _s(j['id']),
    name: _s(j['name']),
    tagline: _s(j['tagline']),
    description: _s(j['description']),
    category: _s(j['category']),
    tags: (j['tags'] as List? ?? const []).map((e) => '$e').toList(),
    icon: _s(j['icon']).isEmpty ? 'AP' : _s(j['icon']),
    iconUrl: _s(j['iconUrl']),
    color: _s(j['color']).isEmpty ? '#f4550f' : _s(j['color']),
    version: _s(j['version']).isEmpty ? 'latest' : _s(j['version']),
    website: _s(j['website']),
    featured: j['featured'] == true,
    enabled: j['enabled'] != false,
    installs: _i(j['installs']),
    components: (j['components'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreAppComponent.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    params: (j['params'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreAppParam.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    compose: _s(j['compose']),
    versions: (j['versions'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreAppVersion.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    updatedAt: _s(j['updatedAt']),
  );
}

class StoreAppVersion {
  const StoreAppVersion({
    required this.version,
    required this.notes,
    this.compose = '',
    this.params = const [],
    this.publishedAt = '',
  });

  final String version;
  final String notes;
  final String compose;
  final List<StoreAppParam> params;
  final String publishedAt;

  factory StoreAppVersion.fromJson(Map<String, dynamic> j) => StoreAppVersion(
    version: _s(j['version']),
    notes: _s(j['notes']),
    compose: _s(j['compose']),
    params: (j['params'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreAppParam.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    publishedAt: _s(j['publishedAt']),
  );
}

Map<String, String> _strMap(Object? raw) {
  if (raw is! Map) return const {};
  return {
    for (final e in raw.entries) '${e.key}': _s(e.value),
  };
}

Map<String, bool> _boolMap(Object? raw) {
  if (raw is! Map) return const {};
  return {
    for (final e in raw.entries)
      if (e.value == true) '${e.key}': true,
  };
}

class StoreMeta {
  const StoreMeta({
    required this.templateId,
    required this.appName,
    required this.version,
    this.pinned = false,
    this.componentVersions = const {},
    this.pinnedComponents = const {},
    this.installedAt = '',
    this.updatedAt = '',
  });

  final String templateId;
  final String appName;
  final String version;
  final bool pinned;
  final Map<String, String> componentVersions;
  final Map<String, bool> pinnedComponents;
  final String installedAt;
  final String updatedAt;

  factory StoreMeta.fromJson(Map<String, dynamic> j) => StoreMeta(
    templateId: _s(j['templateId']),
    appName: _s(j['appName']),
    version: _s(j['version']),
    pinned: j['pinned'] == true,
    componentVersions: _strMap(j['componentVersions']),
    pinnedComponents: _boolMap(j['pinnedComponents']),
    installedAt: _s(j['installedAt']),
    updatedAt: _s(j['updatedAt']),
  );
}

class StoreUpdateInfo {
  const StoreUpdateInfo({
    required this.managed,
    this.templateId = '',
    this.appName = '',
    this.currentVersion = '',
    this.latestVersion = '',
    this.pinned = false,
    this.pinnedComponents = const {},
    this.componentVersions = const {},
    this.components = const [],
    this.available = false,
    this.notes = '',
    this.versions = const [],
  });

  final bool managed;
  final String templateId;
  final String appName;
  final String currentVersion;
  final String latestVersion;
  final bool pinned;
  final Map<String, bool> pinnedComponents;
  final Map<String, String> componentVersions;
  final List<StoreAppComponent> components;
  final bool available;
  final String notes;
  final List<StoreAppVersion> versions;

  bool get anyPinned =>
      pinned || pinnedComponents.values.any((element) => element);

  factory StoreUpdateInfo.fromJson(Map<String, dynamic> j) => StoreUpdateInfo(
    managed: j['managed'] == true,
    templateId: _s(j['templateId']),
    appName: _s(j['appName']),
    currentVersion: _s(j['currentVersion']),
    latestVersion: _s(j['latestVersion']),
    pinned: j['pinned'] == true,
    pinnedComponents: _boolMap(j['pinnedComponents']),
    componentVersions: _strMap(j['componentVersions']),
    components: (j['components'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreAppComponent.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    available: j['available'] == true,
    notes: _s(j['notes']),
    versions: (j['versions'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => StoreAppVersion.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}
