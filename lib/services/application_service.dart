import 'package:flutter/foundation.dart';
import 'api_client.dart';

/// 应用服务
class ApplicationService {
  final ApiClient _apiClient;

  ApplicationService(this._apiClient);

  /// 获取应用详情
  Future<Map<String, dynamic>> getApplicationById(String applicationId) async {
    try {
      final response = await _apiClient.get(
        '/application.one',
        params: {'applicationId': applicationId},
      );

      debugPrint('📦 应用详情接口返回: ${response.data}');
      
      if (response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
      
      throw Exception('Invalid response format');
    } catch (e) {
      debugPrint('❌ 获取应用详情失败: $e');
      rethrow;
    }
  }

  /// 启动应用
  Future<void> startApplication(String applicationId) async {
    try {
      await _apiClient.post(
        '/application.start',
        data: {'applicationId': applicationId},
      );
    } catch (e) {
      debugPrint('❌ 启动应用失败: $e');
      rethrow;
    }
  }

  /// 停止应用
  Future<void> stopApplication(String applicationId) async {
    try {
      await _apiClient.post(
        '/application.stop',
        data: {'applicationId': applicationId},
      );
    } catch (e) {
      debugPrint('❌ 停止应用失败: $e');
      rethrow;
    }
  }

  /// 部署应用
  Future<void> deployApplication(String applicationId, {String? title, String? description}) async {
    try {
      await _apiClient.post(
        '/application.deploy',
        data: {
          'applicationId': applicationId,
          if (title != null) 'title': title,
          if (description != null) 'description': description,
        },
      );
    } catch (e) {
      debugPrint('❌ 部署应用失败: $e');
      rethrow;
    }
  }

  /// 删除应用
  Future<void> deleteApplication(String applicationId) async {
    try {
      await _apiClient.post(
        '/application.delete',
        data: {'applicationId': applicationId},
      );
    } catch (e) {
      debugPrint('❌ 删除应用失败: $e');
      rethrow;
    }
  }
}

