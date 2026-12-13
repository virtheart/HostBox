/// 和面板 `/api/v1` 对应的数据模型。字段名和后端 JSON 保持一致，缺字段时给安全的默认值。
library;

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
  });

  final double cpu;
  final double mem;
  final int memUsed;
  final int memTotal;
  final double disk;
  final int diskUsed;
  final int diskTotal;

  factory Usage.fromJson(Map<String, dynamic> j) => Usage(
        cpu: _d(j['cpu']),
        mem: _d(j['mem']),
        memUsed: _i(j['memUsed']),
        memTotal: _i(j['memTotal']),
        disk: _d(j['disk']),
        diskUsed: _i(j['diskUsed']),
        diskTotal: _i(j['diskTotal']),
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
  const PortInfo({required this.private, required this.public, required this.type});

  final int private;
  final int public;
  final String type;

  factory PortInfo.fromJson(Map<String, dynamic> j) =>
      PortInfo(private: _i(j['private']), public: _i(j['public']), type: _s(j['type']));

  String get text => public > 0 ? '$public→$private' : '$private';
}

class ContainerInfo {
  const ContainerInfo({
    required this.id,
    required this.name,
    required this.image,
    required this.state,
    required this.status,
    required this.ports,
  });

  final String id;
  final String name;
  final String image;
  final String state;
  final String status;
  final List<PortInfo> ports;

  bool get running => state == 'running';

  factory ContainerInfo.fromJson(Map<String, dynamic> j) => ContainerInfo(
        id: _s(j['id']),
        name: _s(j['name']),
        image: _s(j['image']),
        state: _s(j['state']),
        status: _s(j['status']),
        ports: (j['ports'] as List? ?? const []).whereType<Map>().map((e) => PortInfo.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
}

class Overview {
  const Overview({required this.server, required this.counts, required this.usage, required this.containers});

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
    this.containerId,
  });

  final String name;
  final String type;
  final String image;
  final String state;
  final String status;
  final String? containerId;

  bool get running => state == 'running';

  factory ServiceState.fromJson(Map<String, dynamic> j) => ServiceState(
        name: _s(j['name']),
        type: _s(j['type']),
        image: _s(j['image']),
        state: _s(j['state']),
        status: _s(j['status']),
        containerId: j['containerId'] == null ? null : _s(j['containerId']),
      );
}

class ProjectSummary {
  const ProjectSummary({
    required this.id,
    required this.name,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.services,
    required this.running,
    required this.total,
  });

  final int id;
  final String name;
  final String title;
  final String createdAt;
  final String updatedAt;
  final List<ServiceState> services;
  final int running;
  final int total;

  factory ProjectSummary.fromJson(Map<String, dynamic> j) => ProjectSummary(
        id: _i(j['id']),
        name: _s(j['name']),
        title: _s(j['title']),
        createdAt: _s(j['createdAt']),
        updatedAt: _s(j['updatedAt']),
        services: (j['services'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => ServiceState.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        running: _i(j['running']),
        total: _i(j['total']),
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
  const GraphEdge({required this.id, required this.source, required this.target});

  final String id;
  final String source;
  final String target;

  factory GraphEdge.fromJson(Map<String, dynamic> j) =>
      GraphEdge(id: _s(j['id']), source: _s(j['source']), target: _s(j['target']));

  Map<String, dynamic> toJson() => {'id': id, 'source': source, 'target': target};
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
        createdAt: DateTime.tryParse(_s(j['createdAt'])) ?? DateTime.fromMillisecondsSinceEpoch(0),
        read: j['read'] == true,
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
    required this.nodes,
    required this.edges,
    required this.services,
    required this.compose,
    required this.domains,
    this.job,
  });

  final int id;
  final String name;
  final String title;
  final List<GraphNode> nodes;
  final List<GraphEdge> edges;
  final List<ServiceState> services;
  final String compose;
  final List<DomainInfo> domains;
  final Job? job;

  factory ProjectDetail.fromJson(Map<String, dynamic> j) {
    final project = _m(j['project']);
    final graph = _m(j['graph']);
    return ProjectDetail(
      id: _i(project['id']),
      name: _s(project['name']),
      title: _s(project['title']),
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
    );
  }

  Map<String, dynamic> graphJson() => {
        'nodes': nodes.map((n) => n.toJson()).toList(),
        'edges': edges.map((e) => e.toJson()).toList(),
      };
}

class SeriesPoint {
  const SeriesPoint({required this.t, required this.cpu, required this.mem});

  final int t;
  final double cpu;
  final double mem;

  factory SeriesPoint.fromJson(Map<String, dynamic> j) =>
      SeriesPoint(t: _i(j['t']), cpu: _d(j['cpu']), mem: _d(j['mem']));
}

class MonitorSeries {
  const MonitorSeries({required this.host, required this.containers});

  final List<SeriesPoint> host;
  final Map<String, List<SeriesPoint>> containers;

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
      host: (j['host'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SeriesPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      containers: containers,
    );
  }
}

String _s(dynamic v) => v == null ? '' : '$v';
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};
