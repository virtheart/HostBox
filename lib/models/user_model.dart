/// API 密钥模型
class ApiKeyModel {
  final String? id;
  final String? name;
  final String? start;
  final String? prefix;
  final String? key;
  final bool? enabled;
  final bool? rateLimitEnabled;
  final int? rateLimitMax;
  final int? requestCount;
  final String? lastRequest;
  final String? createdAt;

  ApiKeyModel({
    this.id,
    this.name,
    this.start,
    this.prefix,
    this.key,
    this.enabled,
    this.rateLimitEnabled,
    this.rateLimitMax,
    this.requestCount,
    this.lastRequest,
    this.createdAt,
  });

  factory ApiKeyModel.fromJson(Map<String, dynamic> json) {
    return ApiKeyModel(
      id: json['id'] as String?,
      name: json['name'] as String?,
      start: json['start'] as String?,
      prefix: json['prefix'] as String?,
      key: json['key'] as String?,
      enabled: json['enabled'] as bool?,
      rateLimitEnabled: json['rateLimitEnabled'] as bool?,
      rateLimitMax: json['rateLimitMax'] as int?,
      requestCount: json['requestCount'] as int?,
      lastRequest: json['lastRequest'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'start': start,
      'prefix': prefix,
      'key': key,
      'enabled': enabled,
      'rateLimitEnabled': rateLimitEnabled,
      'rateLimitMax': rateLimitMax,
      'requestCount': requestCount,
      'lastRequest': lastRequest,
      'createdAt': createdAt,
    };
  }
}

/// 指标配置模型
class MetricsConfigModel {
  final ServerMetricsConfig? server;
  final ContainerMetricsConfig? containers;

  MetricsConfigModel({
    this.server,
    this.containers,
  });

  factory MetricsConfigModel.fromJson(Map<String, dynamic> json) {
    return MetricsConfigModel(
      server: json['server'] != null
          ? ServerMetricsConfig.fromJson(json['server'] as Map<String, dynamic>)
          : null,
      containers: json['containers'] != null
          ? ContainerMetricsConfig.fromJson(json['containers'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'server': server?.toJson(),
      'containers': containers?.toJson(),
    };
  }
}

class ServerMetricsConfig {
  final int? port;
  final String? type;
  final int? refreshRate;
  final int? retentionDays;

  ServerMetricsConfig({
    this.port,
    this.type,
    this.refreshRate,
    this.retentionDays,
  });

  factory ServerMetricsConfig.fromJson(Map<String, dynamic> json) {
    return ServerMetricsConfig(
      port: json['port'] as int?,
      type: json['type'] as String?,
      refreshRate: json['refreshRate'] as int?,
      retentionDays: json['retentionDays'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'port': port,
      'type': type,
      'refreshRate': refreshRate,
      'retentionDays': retentionDays,
    };
  }
}

class ContainerMetricsConfig {
  final int? refreshRate;

  ContainerMetricsConfig({
    this.refreshRate,
  });

  factory ContainerMetricsConfig.fromJson(Map<String, dynamic> json) {
    return ContainerMetricsConfig(
      refreshRate: json['refreshRate'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'refreshRate': refreshRate,
    };
  }
}

/// 用户详细信息模型
class UserDetailModel {
  final String? id;
  final String? name;
  final String? email;
  final String? image;
  final bool? isRegistered;
  final bool? twoFactorEnabled;
  final bool? emailVerified;
  final String? serverIp;
  final String? host;
  final String? certificateType;
  final bool? https;
  final String? letsEncryptEmail;
  final bool? enableDockerCleanup;
  final String? logCleanupCron;
  final bool? cleanupCacheApplications;
  final bool? cleanupCacheOnPreviews;
  final bool? cleanupCacheOnCompose;
  final String? role;
  final bool? enablePaidFeatures;
  final String? createdAt;
  final String? updatedAt;
  final MetricsConfigModel? metricsConfig;
  final List<ApiKeyModel>? apiKeys;

  UserDetailModel({
    this.id,
    this.name,
    this.email,
    this.image,
    this.isRegistered,
    this.twoFactorEnabled,
    this.emailVerified,
    this.serverIp,
    this.host,
    this.certificateType,
    this.https,
    this.letsEncryptEmail,
    this.enableDockerCleanup,
    this.logCleanupCron,
    this.cleanupCacheApplications,
    this.cleanupCacheOnPreviews,
    this.cleanupCacheOnCompose,
    this.role,
    this.enablePaidFeatures,
    this.createdAt,
    this.updatedAt,
    this.metricsConfig,
    this.apiKeys,
  });

  factory UserDetailModel.fromJson(Map<String, dynamic> json) {
    return UserDetailModel(
      id: json['id'] as String?,
      name: json['name'] as String?,
      email: json['email'] as String?,
      image: json['image'] as String?,
      isRegistered: json['isRegistered'] as bool?,
      twoFactorEnabled: json['twoFactorEnabled'] as bool?,
      emailVerified: json['emailVerified'] as bool?,
      serverIp: json['serverIp'] as String?,
      host: json['host'] as String?,
      certificateType: json['certificateType'] as String?,
      https: json['https'] as bool?,
      letsEncryptEmail: json['letsEncryptEmail'] as String?,
      enableDockerCleanup: json['enableDockerCleanup'] as bool?,
      logCleanupCron: json['logCleanupCron'] as String?,
      cleanupCacheApplications: json['cleanupCacheApplications'] as bool?,
      cleanupCacheOnPreviews: json['cleanupCacheOnPreviews'] as bool?,
      cleanupCacheOnCompose: json['cleanupCacheOnCompose'] as bool?,
      role: json['role'] as String?,
      enablePaidFeatures: json['enablePaidFeatures'] as bool?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
      metricsConfig: json['metricsConfig'] != null
          ? MetricsConfigModel.fromJson(json['metricsConfig'] as Map<String, dynamic>)
          : null,
      apiKeys: json['apiKeys'] != null
          ? (json['apiKeys'] as List).map((e) => ApiKeyModel.fromJson(e as Map<String, dynamic>)).toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'image': image,
      'isRegistered': isRegistered,
      'twoFactorEnabled': twoFactorEnabled,
      'emailVerified': emailVerified,
      'serverIp': serverIp,
      'host': host,
      'certificateType': certificateType,
      'https': https,
      'letsEncryptEmail': letsEncryptEmail,
      'enableDockerCleanup': enableDockerCleanup,
      'logCleanupCron': logCleanupCron,
      'cleanupCacheApplications': cleanupCacheApplications,
      'cleanupCacheOnPreviews': cleanupCacheOnPreviews,
      'cleanupCacheOnCompose': cleanupCacheOnCompose,
      'role': role,
      'enablePaidFeatures': enablePaidFeatures,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'metricsConfig': metricsConfig?.toJson(),
      'apiKeys': apiKeys?.map((e) => e.toJson()).toList(),
    };
  }
}

/// 用户权限模型
class UserModel {
  final String? id;
  final String? organizationId;
  final String? userId;
  final String? role;
  final String? createdAt;
  final bool? canCreateProjects;
  final bool? canAccessToSSHKeys;
  final bool? canCreateServices;
  final bool? canDeleteProjects;
  final bool? canDeleteServices;
  final bool? canAccessToDocker;
  final bool? canAccessToAPI;
  final bool? canAccessToGitProviders;
  final bool? canAccessToTraefikFiles;
  final bool? canDeleteEnvironments;
  final bool? canCreateEnvironments;
  final List<String>? accessedProjects;
  final List<String>? accessedEnvironments;
  final List<String>? accessedServices;
  final UserDetailModel? user;

  UserModel({
    this.id,
    this.organizationId,
    this.userId,
    this.role,
    this.createdAt,
    this.canCreateProjects,
    this.canAccessToSSHKeys,
    this.canCreateServices,
    this.canDeleteProjects,
    this.canDeleteServices,
    this.canAccessToDocker,
    this.canAccessToAPI,
    this.canAccessToGitProviders,
    this.canAccessToTraefikFiles,
    this.canDeleteEnvironments,
    this.canCreateEnvironments,
    this.accessedProjects,
    this.accessedEnvironments,
    this.accessedServices,
    this.user,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String?,
      organizationId: json['organizationId'] as String?,
      userId: json['userId'] as String?,
      role: json['role'] as String?,
      createdAt: json['createdAt'] as String?,
      canCreateProjects: json['canCreateProjects'] as bool?,
      canAccessToSSHKeys: json['canAccessToSSHKeys'] as bool?,
      canCreateServices: json['canCreateServices'] as bool?,
      canDeleteProjects: json['canDeleteProjects'] as bool?,
      canDeleteServices: json['canDeleteServices'] as bool?,
      canAccessToDocker: json['canAccessToDocker'] as bool?,
      canAccessToAPI: json['canAccessToAPI'] as bool?,
      canAccessToGitProviders: json['canAccessToGitProviders'] as bool?,
      canAccessToTraefikFiles: json['canAccessToTraefikFiles'] as bool?,
      canDeleteEnvironments: json['canDeleteEnvironments'] as bool?,
      canCreateEnvironments: json['canCreateEnvironments'] as bool?,
      accessedProjects: json['accessedProjects'] != null
          ? List<String>.from(json['accessedProjects'] as List)
          : null,
      accessedEnvironments: json['accessedEnvironments'] != null
          ? List<String>.from(json['accessedEnvironments'] as List)
          : null,
      accessedServices: json['accessedServices'] != null
          ? List<String>.from(json['accessedServices'] as List)
          : null,
      user: json['user'] != null
          ? UserDetailModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'organizationId': organizationId,
      'userId': userId,
      'role': role,
      'createdAt': createdAt,
      'canCreateProjects': canCreateProjects,
      'canAccessToSSHKeys': canAccessToSSHKeys,
      'canCreateServices': canCreateServices,
      'canDeleteProjects': canDeleteProjects,
      'canDeleteServices': canDeleteServices,
      'canAccessToDocker': canAccessToDocker,
      'canAccessToAPI': canAccessToAPI,
      'canAccessToGitProviders': canAccessToGitProviders,
      'canAccessToTraefikFiles': canAccessToTraefikFiles,
      'canDeleteEnvironments': canDeleteEnvironments,
      'canCreateEnvironments': canCreateEnvironments,
      'accessedProjects': accessedProjects,
      'accessedEnvironments': accessedEnvironments,
      'accessedServices': accessedServices,
      'user': user?.toJson(),
    };
  }
}

