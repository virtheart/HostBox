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
  
  EnvironmentModel({
    required this.environmentId,
    required this.name,
    this.description,
    this.createdAt,
    this.applications,
    this.compose,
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'environmentId': environmentId,
      'name': name,
      'description': description,
      'createdAt': createdAt,
      'applications': applications?.map((app) => app.toJson()).toList(),
      'compose': compose?.map((c) => c.toJson()).toList(),
    };
  }
}

/// 应用模型
class ApplicationModel {
  final String applicationId;
  final String name;
  final String appName;
  final String? description;
  final String? applicationStatus;
  final String? createdAt;
  
  ApplicationModel({
    required this.applicationId,
    required this.name,
    required this.appName,
    this.description,
    this.applicationStatus,
    this.createdAt,
  });

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    return ApplicationModel(
      applicationId: json['applicationId'] as String,
      name: json['name'] as String,
      appName: json['appName'] as String,
      description: json['description'] as String?,
      applicationStatus: json['applicationStatus'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'applicationId': applicationId,
      'name': name,
      'appName': appName,
      'description': description,
      'applicationStatus': applicationStatus,
      'createdAt': createdAt,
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
  
  ComposeModel({
    required this.composeId,
    required this.name,
    required this.appName,
    this.description,
    this.composeStatus,
    this.createdAt,
  });

  factory ComposeModel.fromJson(Map<String, dynamic> json) {
    return ComposeModel(
      composeId: json['composeId'] as String,
      name: json['name'] as String,
      appName: json['appName'] as String,
      description: json['description'] as String?,
      composeStatus: json['composeStatus'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'composeId': composeId,
      'name': name,
      'appName': appName,
      'description': description,
      'composeStatus': composeStatus,
      'createdAt': createdAt,
    };
  }
}

