import 'api_client.dart';

/// 服务详情相关 API 调用
class ServiceDetailApi {
  final ApiClient _apiClient;

  ServiceDetailApi(this._apiClient);

  // ==================== Docker 相关 ====================

  /// 获取容器列表（通过应用名称匹配）
  /// GET /docker.getContainersByAppNameMatch
  Future<List<Map<String, dynamic>>> getContainersByAppNameMatch({
    required String appName,
    String? appType,
    String? serverId,
  }) async {
    try {
      final response = await _apiClient.get(
        '/docker.getContainersByAppNameMatch',
        params: {
          'appName': appName,
          if (appType != null) 'appType': appType,
          if (serverId != null && serverId.isNotEmpty) 'serverId': serverId,
        },
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Domain 相关 ====================

  /// 检查是否可以生成 Traefik.me 域名
  /// GET /domain.canGenerateTraefikMeDomains
  Future<bool> canGenerateTraefikMeDomains({String? serverId}) async {
    try {
      final response = await _apiClient.get(
        '/domain.canGenerateTraefikMeDomains',
        params: serverId != null ? {'serverId': serverId} : null,
      );
      
      if (response.data is bool) {
        return response.data as bool;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// 获取单个域名信息
  /// GET /domain.one
  Future<Map<String, dynamic>?> getDomainOne(String domainId) async {
    try {
      final response = await _apiClient.get(
        '/domain.one',
        params: {'domainId': domainId},
      );
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 验证域名解析
  /// POST /domain.validateDomain
  Future<Map<String, dynamic>?> validateDomain({
    required String domain,
    String? serverIp,
  }) async {
    try {
      final response = await _apiClient.post(
        '/domain.validateDomain',
        data: {
          'domain': domain,
          if (serverIp != null) 'serverIp': serverIp,
        },
      );
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 根据应用 ID 获取域名列表
  /// GET /domain.byApplicationId
  Future<List<Map<String, dynamic>>> getDomainsByApplicationId(String applicationId) async {
    try {
      final response = await _apiClient.get(
        '/domain.byApplicationId',
        params: {'applicationId': applicationId},
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  /// 根据 Compose ID 获取域名列表
  /// GET /domain.byComposeId
  Future<List<Map<String, dynamic>>> getDomainsByComposeId(String composeId) async {
    try {
      final response = await _apiClient.get(
        '/domain.byComposeId',
        params: {'composeId': composeId},
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Application 相关 ====================

  /// 读取应用监控数据
  /// GET /application.readAppMonitoring
  Future<Map<String, dynamic>?> readAppMonitoring(String applicationId) async {
    try {
      final response = await _apiClient.get(
        '/application.readAppMonitoring',
        params: {'applicationId': applicationId},
      );
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 保存环境变量
  /// POST /application.saveEnvironment
  Future<Map<String, dynamic>> saveEnvironment({
    required String applicationId,
    required String env,
    String? buildArgs,
    String? buildSecrets,
  }) async {
    try {
      final response = await _apiClient.post(
        '/application.saveEnvironment',
        data: {
          '0': {
            'json': {
              'env': env,
              'buildArgs': buildArgs ?? '',
              'buildSecrets': buildSecrets ?? '',
              'applicationId': applicationId,
            }
          }
        },
      );
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e) {
      rethrow;
    }
  }

  /// 更新应用配置
  /// POST /application.update
  Future<Map<String, dynamic>> updateApplication(
    String applicationId,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _apiClient.post(
        '/application.update',
        data: {
          'applicationId': applicationId,
          ...data,
        },
      );
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      return {};
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Deployment 相关 ====================

  /// 获取应用的所有部署
  /// GET /deployment.all
  Future<List<Map<String, dynamic>>> getDeploymentsByApplication(String applicationId) async {
    try {
      final response = await _apiClient.get(
        '/deployment.all',
        params: {'applicationId': applicationId},
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  /// 获取 Compose 的所有部署
  /// GET /deployment.allByCompose
  Future<List<Map<String, dynamic>>> getDeploymentsByCompose(String composeId) async {
    try {
      final response = await _apiClient.get(
        '/deployment.allByCompose',
        params: {'composeId': composeId},
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Preview Deployment 相关 ====================

  /// 获取应用的所有预览部署
  /// GET /previewDeployment.all
  Future<List<Map<String, dynamic>>> getPreviewDeployments(String applicationId) async {
    try {
      final response = await _apiClient.get(
        '/previewDeployment.all',
        params: {'applicationId': applicationId},
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Schedule 相关 ====================

  /// 获取计划任务列表
  /// GET /schedule.list
  Future<List<Map<String, dynamic>>> getSchedules({
    required String id,
    required String scheduleType, // application, compose, server, dokploy-server
  }) async {
    try {
      final response = await _apiClient.get(
        '/schedule.list',
        params: {
          'id': id,
          'scheduleType': scheduleType,
        },
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Volume Backups 相关 ====================

  /// 获取卷备份列表
  /// GET /volumeBackups.list
  Future<List<Map<String, dynamic>>> getVolumeBackups({
    required String id,
    required String volumeBackupType, // application, postgres, mysql, mariadb, mongo, redis, compose
  }) async {
    try {
      final response = await _apiClient.get(
        '/volumeBackups.list',
        params: {
          'id': id,
          'volumeBackupType': volumeBackupType,
        },
      );
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  // ==================== Git Providers 相关 ====================

  /// 获取 GitHub Providers
  /// GET /github.githubProviders
  Future<List<Map<String, dynamic>>> getGithubProviders() async {
    try {
      final response = await _apiClient.get('/github.githubProviders');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// 获取 GitLab Providers
  /// GET /gitlab.gitlabProviders
  Future<List<Map<String, dynamic>>> getGitlabProviders() async {
    try {
      final response = await _apiClient.get('/gitlab.gitlabProviders');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// 获取 Bitbucket Providers
  /// GET /bitbucket.bitbucketProviders
  Future<List<Map<String, dynamic>>> getBitbucketProviders() async {
    try {
      final response = await _apiClient.get('/bitbucket.bitbucketProviders');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// 获取 Gitea Providers
  /// GET /gitea.giteaProviders
  Future<List<Map<String, dynamic>>> getGiteaProviders() async {
    try {
      final response = await _apiClient.get('/gitea.giteaProviders');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ==================== Settings & User 相关 ====================

  /// 检查是否为云版本
  /// GET /settings.isCloud
  Future<bool> isCloud() async {
    try {
      final response = await _apiClient.get('/settings.isCloud');
      return response.data == true;
    } catch (e) {
      return false;
    }
  }

  /// 获取用户信息
  /// GET /user.get
  Future<Map<String, dynamic>?> getUserInfo() async {
    try {
      final response = await _apiClient.get('/user.get');
      
      if (response.data is Map) {
        return Map<String, dynamic>.from(response.data);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// 检查用户是否有 Root 权限
  /// GET /user.haveRootAccess
  Future<bool> haveRootAccess() async {
    try {
      final response = await _apiClient.get('/user.haveRootAccess');
      return response.data == true;
    } catch (e) {
      return false;
    }
  }

  /// 获取 Dokploy 版本
  /// GET /settings.getDokployVersion
  Future<String?> getDokployVersion() async {
    try {
      final response = await _apiClient.get('/settings.getDokployVersion');
      return response.data?.toString();
    } catch (e) {
      return null;
    }
  }

  /// 获取所有项目
  /// GET /project.all
  Future<List<Map<String, dynamic>>> getAllProjects() async {
    try {
      final response = await _apiClient.get('/project.all');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  /// 获取所有组织
  /// GET /organization.all
  Future<List<Map<String, dynamic>>> getAllOrganizations() async {
    try {
      final response = await _apiClient.get('/organization.all');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  /// 获取用户邀请列表
  /// GET /user.getInvitations
  Future<List<Map<String, dynamic>>> getUserInvitations() async {
    try {
      final response = await _apiClient.get('/user.getInvitations');
      
      if (response.data is List) {
        return List<Map<String, dynamic>>.from(response.data);
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }
}

