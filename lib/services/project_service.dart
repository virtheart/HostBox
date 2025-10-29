import '../models/project_model.dart';
import 'api_client.dart';

/// 项目服务
/// API 文档: https://docs.dokploy.com/docs/api
class ProjectService {
  final ApiClient _apiClient = ApiClient();

  /// 获取所有项目
  /// API: project.all (GET)
  /// 返回所有项目及其包含的应用列表
  Future<List<ProjectModel>> getAllProjects() async {
    try {
      final response = await _apiClient.get('/project.all');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data.map((json) => ProjectModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('获取项目列表失败: $e');
      return [];
    }
  }

  /// 从所有项目的所有环境中提取所有应用
  /// 架构：Project -> Environments -> Applications
  Future<List<ApplicationModel>> getAllApplications() async {
    try {
      final projects = await getAllProjects();
      final List<ApplicationModel> allApps = [];
      
      for (var project in projects) {
        if (project.environments != null) {
          for (var environment in project.environments!) {
            if (environment.applications != null) {
              allApps.addAll(environment.applications!);
            }
          }
        }
      }
      
      print('找到 ${allApps.length} 个应用');
      return allApps;
    } catch (e) {
      print('获取应用列表失败: $e');
      return [];
    }
  }
}

