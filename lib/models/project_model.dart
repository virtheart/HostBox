/// 项目模型
class ProjectModel {
  final String projectId;
  final String name;
  final String? description;
  final String? createdAt;
  final List<EnvironmentModel>? environments;
  
  ProjectModel({
    required this.projectId,
    required this.name,
    this.description,
    this.createdAt,
    this.environments,
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      projectId: json['projectId'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      createdAt: json['createdAt'] as String?,
      environments: (json['environments'] as List<dynamic>?)
          ?.map((env) => EnvironmentModel.fromJson(env as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'projectId': projectId,
      'name': name,
      'description': description,
      'createdAt': createdAt,
      'environments': environments?.map((env) => env.toJson()).toList(),
    };
  }
}

/// 环境模型
class EnvironmentModel {
  final String environmentId;
  final String name;
  final String? description;
  final String? createdAt;
  final List<ApplicationModel>? applications;
  final List<ComposeModel>? compose;
  final List<DatabaseServiceModel>? mysql;
  final List<DatabaseServiceModel>? postgres;
  final List<DatabaseServiceModel>? redis;
  final List<DatabaseServiceModel>? mongo;
  final List<DatabaseServiceModel>? mariadb;
  
  EnvironmentModel({
    required this.environmentId,
    required this.name,
    this.description,
    this.createdAt,
    this.applications,
    this.compose,
    this.mysql,
    this.postgres,
    this.redis,
    this.mongo,
    this.mariadb,
  });

  factory EnvironmentModel.fromJson(Map<String, dynamic> json) {
    return EnvironmentModel(
      environmentId: json['environmentId'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      createdAt: json['createdAt'] as String?,
      applications: (json['applications'] as List<dynamic>?)
          ?.map((app) => ApplicationModel.fromJson(app as Map<String, dynamic>))
          .toList(),
      compose: (json['compose'] as List<dynamic>?)
          ?.map((c) => ComposeModel.fromJson(c as Map<String, dynamic>))
          .toList(),
      mysql: (json['mysql'] as List<dynamic>?)
          ?.map((db) => DatabaseServiceModel.fromJson(db as Map<String, dynamic>))
          .toList(),
      postgres: (json['postgres'] as List<dynamic>?)
          ?.map((db) => DatabaseServiceModel.fromJson(db as Map<String, dynamic>))
          .toList(),
      redis: (json['redis'] as List<dynamic>?)
          ?.map((db) => DatabaseServiceModel.fromJson(db as Map<String, dynamic>))
          .toList(),
      mongo: (json['mongo'] as List<dynamic>?)
          ?.map((db) => DatabaseServiceModel.fromJson(db as Map<String, dynamic>))
          .toList(),
      mariadb: (json['mariadb'] as List<dynamic>?)
          ?.map((db) => DatabaseServiceModel.fromJson(db as Map<String, dynamic>))
          .toList(),
    );
  }

  /// 统计环境中启用 HTTPS 的域名数量（证书数量）
  int countHttpsDomains() {
    int count = 0;
    
    // 统计应用中的 HTTPS 域名
    if (applications != null) {
      for (var app in applications!) {
        count += app.countHttpsDomains();
      }
    }
    
    // 统计 Compose 中的 HTTPS 域名
    if (compose != null) {
      for (var comp in compose!) {
        count += comp.countHttpsDomains();
      }
    }
    
    return count;
  }

  /// 获取所有服务总数（应用 + Compose + 数据库）
  int get totalServices {
    return (applications?.length ?? 0) +
           (compose?.length ?? 0) +
           (mysql?.length ?? 0) +
           (postgres?.length ?? 0) +
           (redis?.length ?? 0) +
           (mongo?.length ?? 0) +
           (mariadb?.length ?? 0);
  }

  Map<String, dynamic> toJson() {
    return {
      'environmentId': environmentId,
      'name': name,
      'description': description,
      'createdAt': createdAt,
      'applications': applications?.map((app) => app.toJson()).toList(),
      'compose': compose?.map((c) => c.toJson()).toList(),
      'mysql': mysql?.map((db) => db.toJson()).toList(),
      'postgres': postgres?.map((db) => db.toJson()).toList(),
      'redis': redis?.map((db) => db.toJson()).toList(),
      'mongo': mongo?.map((db) => db.toJson()).toList(),
      'mariadb': mariadb?.map((db) => db.toJson()).toList(),
    };
  }
}

/// 应用模型（扩展以支持 project.one 的详细数据）
class ApplicationModel {
  final String applicationId;
  final String name;
  final String appName;
  final String? description;
  final String? applicationStatus;
  final String? createdAt;
  final List<DomainModel>? domains;
  
  // 部署配置
  final String? sourceType; // docker, github, gitlab等
  final String? dockerImage;
  final String? buildType; // nixpacks, dockerfile等
  final int? replicas;
  
  // 环境变量
  final String? env;
  
  // 资源限制
  final String? memoryLimit;
  final String? memoryReservation;
  final String? cpuLimit;
  final String? cpuReservation;
  
  // Git 配置
  final String? repository;
  final String? branch;
  final String? owner;
  
  ApplicationModel({
    required this.applicationId,
    required this.name,
    required this.appName,
    this.description,
    this.applicationStatus,
    this.createdAt,
    this.domains,
    this.sourceType,
    this.dockerImage,
    this.buildType,
    this.replicas,
    this.env,
    this.memoryLimit,
    this.memoryReservation,
    this.cpuLimit,
    this.cpuReservation,
    this.repository,
    this.branch,
    this.owner,
  });

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    return ApplicationModel(
      applicationId: json['applicationId'] as String,
      name: json['name'] as String,
      appName: json['appName'] as String,
      description: json['description'] as String?,
      applicationStatus: json['applicationStatus'] as String?,
      createdAt: json['createdAt'] as String?,
      domains: (json['domains'] as List<dynamic>?)
          ?.map((d) => DomainModel.fromJson(d as Map<String, dynamic>))
          .toList(),
      sourceType: json['sourceType'] as String?,
      dockerImage: json['dockerImage'] as String?,
      buildType: json['buildType'] as String?,
      replicas: json['replicas'] as int?,
      env: json['env'] as String?,
      memoryLimit: json['memoryLimit'] as String?,
      memoryReservation: json['memoryReservation'] as String?,
      cpuLimit: json['cpuLimit'] as String?,
      cpuReservation: json['cpuReservation'] as String?,
      repository: json['repository'] as String?,
      branch: json['branch'] as String?,
      owner: json['owner'] as String?,
    );
  }

  /// 统计启用 HTTPS 的域名数量
  int countHttpsDomains() {
    if (domains == null) return 0;
    return domains!.where((d) => d.https == true).length;
  }

  /// 获取源类型的显示文本
  String get sourceTypeDisplay {
    switch (sourceType?.toLowerCase()) {
      case 'docker':
        return 'Docker';
      case 'github':
        return 'GitHub';
      case 'gitlab':
        return 'GitLab';
      case 'gitea':
        return 'Gitea';
      case 'bitbucket':
        return 'Bitbucket';
      case 'git':
        return 'Git';
      default:
        return sourceType ?? 'Unknown';
    }
  }

  /// 获取构建类型的显示文本
  String get buildTypeDisplay {
    switch (buildType?.toLowerCase()) {
      case 'nixpacks':
        return 'Nixpacks';
      case 'dockerfile':
        return 'Dockerfile';
      case 'heroku_buildpacks':
        return 'Heroku Buildpacks';
      case 'paketo_buildpacks':
        return 'Paketo Buildpacks';
      case 'static':
        return 'Static';
      case 'railpack':
        return 'Railpack';
      default:
        return buildType ?? 'Unknown';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'applicationId': applicationId,
      'name': name,
      'appName': appName,
      'description': description,
      'applicationStatus': applicationStatus,
      'createdAt': createdAt,
      'domains': domains?.map((d) => d.toJson()).toList(),
      'sourceType': sourceType,
      'dockerImage': dockerImage,
      'buildType': buildType,
      'replicas': replicas,
      'env': env,
      'memoryLimit': memoryLimit,
      'memoryReservation': memoryReservation,
      'cpuLimit': cpuLimit,
      'cpuReservation': cpuReservation,
      'repository': repository,
      'branch': branch,
      'owner': owner,
    };
  }
}

/// 域名模型
class DomainModel {
  final String domainId;
  final String host;
  final bool? https;
  final int? port;
  final String? path;
  
  DomainModel({
    required this.domainId,
    required this.host,
    this.https,
    this.port,
    this.path,
  });

  factory DomainModel.fromJson(Map<String, dynamic> json) {
    return DomainModel(
      domainId: json['domainId'] as String,
      host: json['host'] as String,
      https: json['https'] as bool?,
      port: json['port'] as int?,
      path: json['path'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'domainId': domainId,
      'host': host,
      'https': https,
      'port': port,
      'path': path,
    };
  }
}

/// Compose 服务模型
class ComposeModel {
  final String composeId;
  final String name;
  final String appName;
  final String? description;
  final String? composeStatus;
  final String? createdAt;
  final List<DomainModel>? domains;
  final String? sourceType;
  final String? composeType; // docker-compose 或 stack
  
  ComposeModel({
    required this.composeId,
    required this.name,
    required this.appName,
    this.description,
    this.composeStatus,
    this.createdAt,
    this.domains,
    this.sourceType,
    this.composeType,
  });

  factory ComposeModel.fromJson(Map<String, dynamic> json) {
    return ComposeModel(
      composeId: json['composeId'] as String,
      name: json['name'] as String,
      appName: json['appName'] as String,
      description: json['description'] as String?,
      composeStatus: json['composeStatus'] as String?,
      createdAt: json['createdAt'] as String?,
      domains: (json['domains'] as List<dynamic>?)
          ?.map((d) => DomainModel.fromJson(d as Map<String, dynamic>))
          .toList(),
      sourceType: json['sourceType'] as String?,
      composeType: json['composeType'] as String?,
    );
  }

  /// 统计启用 HTTPS 的域名数量
  int countHttpsDomains() {
    if (domains == null) return 0;
    return domains!.where((d) => d.https == true).length;
  }

  Map<String, dynamic> toJson() {
    return {
      'composeId': composeId,
      'name': name,
      'appName': appName,
      'description': description,
      'composeStatus': composeStatus,
      'createdAt': createdAt,
      'domains': domains?.map((d) => d.toJson()).toList(),
      'sourceType': sourceType,
      'composeType': composeType,
    };
  }
}

/// 数据库服务模型（MySQL, PostgreSQL, Redis, MongoDB, MariaDB）
class DatabaseServiceModel {
  final String serviceId;
  final String name;
  final String appName;
  final String? description;
  final String? applicationStatus;
  final String? createdAt;
  final String? dockerImage;
  final int? replicas;
  final int? externalPort;
  
  DatabaseServiceModel({
    required this.serviceId,
    required this.name,
    required this.appName,
    this.description,
    this.applicationStatus,
    this.createdAt,
    this.dockerImage,
    this.replicas,
    this.externalPort,
  });

  factory DatabaseServiceModel.fromJson(Map<String, dynamic> json) {
    // 根据不同数据库类型的 ID 字段名
    String? id = json['mysqlId'] as String? ??
                 json['postgresId'] as String? ??
                 json['redisId'] as String? ??
                 json['mongoId'] as String? ??
                 json['mariadbId'] as String? ??
                 '';
    
    return DatabaseServiceModel(
      serviceId: id,
      name: json['name'] as String,
      appName: json['appName'] as String,
      description: json['description'] as String?,
      applicationStatus: json['applicationStatus'] as String?,
      createdAt: json['createdAt'] as String?,
      dockerImage: json['dockerImage'] as String?,
      replicas: json['replicas'] as int?,
      externalPort: json['externalPort'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'serviceId': serviceId,
      'name': name,
      'appName': appName,
      'description': description,
      'applicationStatus': applicationStatus,
      'createdAt': createdAt,
      'dockerImage': dockerImage,
      'replicas': replicas,
      'externalPort': externalPort,
    };
  }
}
