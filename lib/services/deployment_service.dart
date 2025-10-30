import 'package:flutter/foundation.dart';
import '../models/deployment_model.dart';
import 'api_client.dart';
import 'project_service.dart';

/// 部署服务
/// API 文档: https://docs.dokploy.com/docs/api
class DeploymentService {
  final ApiClient _apiClient = ApiClient();
  final ProjectService _projectService = ProjectService();

  /// 获取特定应用的所有部署
  /// API: deployment.all?applicationId=xxx (GET)
  Future<List<DeploymentModel>> getDeploymentsByAppId(String applicationId) async {
    try {
      final response = await _apiClient.get(
        '/deployment.all',
        params: {'applicationId': applicationId},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        
        // 调试：打印第一条部署数据
        if (data.isNotEmpty) {
          debugPrint('📦 部署接口返回数据示例:');
          debugPrint(data.first.toString());
        }
        
        return data.map((json) => DeploymentModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('获取部署列表失败: $e');
      return [];
    }
  }

  /// 获取所有应用的最近部署
  /// 流程：project.all -> 提取 applications -> deployment.all for each app
  Future<List<DeploymentModel>> getRecentDeployments({int limit = 5}) async {
    try {
      // 1. 获取所有应用
      final applications = await _projectService.getAllApplications();
      
      if (applications.isEmpty) {
        return [];
      }

      // 2. 获取每个应用的部署
      List<DeploymentModel> allDeployments = [];
      for (var app in applications) {
        try {
          final deployments = await getDeploymentsByAppId(app.applicationId);
          allDeployments.addAll(deployments);
        } catch (e) {
          debugPrint('获取应用 ${app.name} 的部署失败: $e');
        }
      }

      // 3. 按创建时间降序排序
      allDeployments.sort((a, b) {
        if (a.createdAt == null) return 1;
        if (b.createdAt == null) return -1;
        return b.createdAt!.compareTo(a.createdAt!);
      });

      // 4. 返回最近的几条
      return allDeployments.take(limit).toList();
    } catch (e) {
      debugPrint('获取最近部署失败: $e');
      return [];
    }
  }

  /// 终止部署进程
  /// API: deployment.killProcess (POST)
  Future<bool> killDeployment(String deploymentId) async {
    try {
      final response = await _apiClient.post(
        '/deployment.killProcess',
        data: {'deploymentId': deploymentId},
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('终止部署失败: $e');
      return false;
    }
  }
}

