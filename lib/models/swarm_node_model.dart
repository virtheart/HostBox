/// Swarm 节点模型
/// 
/// 基于 Dokploy API 实际响应格式：
/// {
///   "Availability": "Active",
///   "EngineVersion": "28.5.1",
///   "Hostname": "master01",
///   "ID": "0qkcpmjjf5d6b70b8rnifh3pf",
///   "ManagerStatus": "Leader",
///   "Self": true,
///   "Status": "Ready",
///   "TLSStatus": "Ready"
/// }
class SwarmNodeModel {
  final String id;
  final String hostname;
  final String? availability; // Active, Pause, Drain
  final String? status; // Ready, Down
  final String? engineVersion; // Docker 引擎版本
  final String? managerStatus; // Leader, Reachable, Unavailable, null(worker节点)
  final bool? isSelf; // 是否为当前节点
  final String? tlsStatus; // TLS 状态

  SwarmNodeModel({
    required this.id,
    required this.hostname,
    this.availability,
    this.status,
    this.engineVersion,
    this.managerStatus,
    this.isSelf,
    this.tlsStatus,
  });

  /// 从 JSON 创建 SwarmNodeModel
  /// 
  /// 支持三种格式：
  /// 1. Dokploy swarm.getNodes（扁平 PascalCase）
  /// 2. Dokploy API（扁平 camelCase）
  /// 3. Docker 原生 cluster.getNodes（嵌套格式）
  factory SwarmNodeModel.fromJson(Map<String, dynamic> json) {
    // 检测是否为 Docker 原生嵌套格式
    final bool isDockerNativeFormat = json.containsKey('Spec') && json.containsKey('Description');
    
    if (isDockerNativeFormat) {
      // Docker 原生格式解析
      final spec = json['Spec'] as Map<String, dynamic>? ?? {};
      final description = json['Description'] as Map<String, dynamic>? ?? {};
      final engine = description['Engine'] as Map<String, dynamic>? ?? {};
      final status = json['Status'] as Map<String, dynamic>? ?? {};
      final managerStatus = json['ManagerStatus'] as Map<String, dynamic>?;
      
      // 判断角色
      String? roleText;
      if (managerStatus != null) {
        if (managerStatus['Leader'] == true) {
          roleText = 'Leader';
        } else {
          roleText = 'Manager';
        }
      }
      
      return SwarmNodeModel(
        id: json['ID'] as String? ?? '',
        hostname: description['Hostname'] as String? ?? 'Unknown',
        availability: (spec['Availability'] as String?)?.toLowerCase(),
        status: (status['State'] as String?)?.toLowerCase(),
        engineVersion: engine['EngineVersion'] as String?,
        managerStatus: roleText,
        isSelf: null,
        tlsStatus: null,
      );
    } else {
      // Dokploy 扁平格式（支持 PascalCase 和 camelCase）
      return SwarmNodeModel(
        id: json['ID'] ?? json['id'] ?? '',
        hostname: json['Hostname'] ?? json['hostname'] ?? 'Unknown',
        availability: json['Availability'] ?? json['availability'],
        status: json['Status'] ?? json['status'],
        engineVersion: json['EngineVersion'] ?? json['engineVersion'],
        managerStatus: json['ManagerStatus'] ?? json['managerStatus'],
        isSelf: json['Self'] ?? json['self'],
        tlsStatus: json['TLSStatus'] ?? json['tlsStatus'],
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'ID': id,
      'Hostname': hostname,
      'Availability': availability,
      'Status': status,
      'EngineVersion': engineVersion,
      'ManagerStatus': managerStatus,
      'Self': isSelf,
      'TLSStatus': tlsStatus,
    };
  }

  /// 是否为 Manager 节点
  bool get isManager => managerStatus != null && managerStatus!.isNotEmpty;

  /// 是否为 Worker 节点
  bool get isWorker => !isManager;

  /// 是否在线
  bool get isOnline => status?.toLowerCase() == 'ready';

  /// 是否活跃
  bool get isActive => availability?.toLowerCase() == 'active';

  /// 是否为 Leader
  bool get isLeader => managerStatus?.toLowerCase() == 'leader';

  /// 获取角色文本（用于显示）
  String get role {
    if (isLeader) return 'Leader';
    if (isManager) return 'Manager';
    return 'Worker';
  }

  /// 格式化的引擎版本
  String get formattedEngineVersion {
    if (engineVersion == null) return 'N/A';
    return 'v$engineVersion';
  }

  /// 获取状态文本的翻译键
  String get statusTextKey {
    if (status == null) return 'swarm_status_unknown';
    switch (status!.toLowerCase()) {
      case 'ready':
        return 'swarm_status_ready';
      case 'down':
        return 'swarm_status_down';
      default:
        return 'swarm_status_unknown';
    }
  }

  /// 获取可用性文本的翻译键
  String get availabilityTextKey {
    if (availability == null) return 'swarm_availability_unknown';
    switch (availability!.toLowerCase()) {
      case 'active':
        return 'swarm_availability_active';
      case 'pause':
        return 'swarm_availability_pause';
      case 'drain':
        return 'swarm_availability_drain';
      default:
        return 'swarm_availability_unknown';
    }
  }

  /// 获取角色文本的翻译键
  String get roleTextKey {
    if (isLeader) return 'swarm_role_leader';
    if (isManager) return 'swarm_role_manager';
    return 'swarm_role_worker';
  }
}

/// 节点应用模型
class NodeAppModel {
  final String id;
  final String name;
  final String? status;
  final String? image;

  NodeAppModel({
    required this.id,
    required this.name,
    this.status,
    this.image,
  });

  factory NodeAppModel.fromJson(Map<String, dynamic> json) {
    return NodeAppModel(
      id: json['id'] ?? json['ID'] ?? '',
      name: json['name'] ?? json['Name'] ?? 'Unknown',
      status: json['status'] ?? json['Status'],
      image: json['image'] ?? json['Image'],
    );
  }
}

