import 'package:get/get.dart';
import 'api_client.dart';

/// 设置服务 - 处理系统设置相关的 API 调用
class SettingsService extends GetxService {
  final ApiClient _apiClient = Get.find();

  /// 获取服务器 IP 地址
  /// 调用 settings.getIp 接口，返回 IP 地址字符串
  Future<String> getServerIp() async {
    try {
      final response = await _apiClient.get('/settings.getIp');
      
      // API 直接返回 IP 地址字符串
      if (response.data is String) {
        final ip = response.data as String;
        return ip;
      }
      return '';
    } catch (e) {
      return '';
    }
  }

  /// 获取 Dokploy 版本
  Future<String> getDokployVersion() async {
    try {
      final response = await _apiClient.get('/settings.getDokployVersion');
      if (response.data is String) {
        return response.data as String;
      }
      return 'Unknown';
    } catch (e) {
      return 'Unknown';
    }
  }

  /// 获取最新发布版本
  Future<String> getLatestVersion() async {
    try {
      final response = await _apiClient.get('/settings.getReleaseTag');
      if (response.data is String) {
        return response.data as String;
      }
      return 'Unknown';
    } catch (e) {
      return 'Unknown';
    }
  }

  /// 检查更新
  Future<Map<String, dynamic>?> checkForUpdates() async {
    try {
      final response = await _apiClient.post('/settings.getUpdateData');
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

