import 'package:flutter/foundation.dart';
import 'api_client.dart';

/// 环境管理服务
class EnvironmentService {
  final ApiClient _apiClient = ApiClient();

  /// 创建环境
  /// API: environment.create (POST)
  /// 参数: name (必需), description (可选), projectId (必需)
  Future<Map<String, dynamic>?> createEnvironment({
    required String name,
    String? description,
    required String projectId,
  }) async {
    try {
      final response = await _apiClient.post('/environment.create', data: {
        'name': name,
        if (description != null && description.isNotEmpty) 'description': description,
        'projectId': projectId,
      });
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('创建环境失败: $e');
      return null;
    }
  }

  /// 更新环境
  /// API: environment.update (POST)
  Future<Map<String, dynamic>?> updateEnvironment({
    required String environmentId,
    required String name,
    String? description,
  }) async {
    try {
      final response = await _apiClient.post('/environment.update', data: {
        'environmentId': environmentId,
        'name': name,
        if (description != null && description.isNotEmpty) 'description': description,
      });
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('更新环境失败: $e');
      return null;
    }
  }

  /// 删除环境
  /// API: environment.remove (POST)
  Future<bool> removeEnvironment(String environmentId) async {
    try {
      final response = await _apiClient.post('/environment.remove', data: {
        'environmentId': environmentId,
      });
      
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('删除环境失败: $e');
      return false;
    }
  }
}

