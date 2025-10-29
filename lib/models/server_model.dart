/// 服务器统计模型
class ServerStatsModel {
  final double? cpuUsage;
  final double? memoryUsage;
  final double? diskUsage;
  final int? uptime;
  final String? status;
  
  ServerStatsModel({
    this.cpuUsage,
    this.memoryUsage,
    this.diskUsage,
    this.uptime,
    this.status,
  });

  factory ServerStatsModel.fromJson(Map<String, dynamic> json) {
    return ServerStatsModel(
      cpuUsage: (json['cpuUsage'] as num?)?.toDouble(),
      memoryUsage: (json['memoryUsage'] as num?)?.toDouble(),
      diskUsage: (json['diskUsage'] as num?)?.toDouble(),
      uptime: json['uptime'] as int?,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cpuUsage': cpuUsage,
      'memoryUsage': memoryUsage,
      'diskUsage': diskUsage,
      'uptime': uptime,
      'status': status,
    };
  }
}

/// Docker 容器模型
class DockerContainerModel {
  final String? id;
  final String? name;
  final String? image;
  final String? ports;
  final String? state;
  final String? status;
  
  DockerContainerModel({
    this.id,
    this.name,
    this.image,
    this.ports,
    this.state,
    this.status,
  });

  factory DockerContainerModel.fromJson(Map<String, dynamic> json) {
    return DockerContainerModel(
      id: json['containerId'] as String? ?? json['Id'] as String? ?? json['id'] as String?,
      name: json['name'] as String? ?? json['Name'] as String?,
      image: json['image'] as String? ?? json['Image'] as String?,
      ports: json['ports'] as String? ?? json['Ports'] as String?,
      state: json['state'] as String? ?? json['State'] as String?,
      status: json['status'] as String? ?? json['Status'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'containerId': id,
      'name': name,
      'image': image,
      'ports': ports,
      'state': state,
      'status': status,
    };
  }
}

