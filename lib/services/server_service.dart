import '../models/server_model.dart';
import '../models/certificate_model.dart';
import 'api_client.dart';

/// 服务器服务
/// API 文档: https://docs.dokploy.com/docs/api
class ServerService {
  final ApiClient _apiClient = ApiClient();

  /// 获取服务器统计信息
  /// API: user.getServerMetrics 或 server.getServerMetrics
  Future<ServerStatsModel?> getServerStats() async {
    try {
      // 尝试使用 user.getServerMetrics 获取服务器指标
      final response = await _apiClient.get('/user.getServerMetrics');
      
      if (response.statusCode == 200 && response.data != null) {
        print('成功获取服务器指标');
        return ServerStatsModel.fromJson(response.data);
      }
      print('获取服务器指标返回状态码: ${response.statusCode}');
      return null;
    } catch (e) {
      print('获取服务器统计失败: $e');
      // 如果失败，尝试备用接口
      try {
        final response = await _apiClient.get('/server.getServerMetrics');
        if (response.statusCode == 200 && response.data != null) {
          print('成功获取服务器指标（备用接口）');
          return ServerStatsModel.fromJson(response.data);
        }
      } catch (e2) {
        print('备用接口也失败: $e2');
      }
      return null;
    }
  }

  /// 获取容器指标
  /// API: user.getContainerMetrics
  Future<Map<String, dynamic>?> getContainerMetrics() async {
    try {
      final response = await _apiClient.get('/user.getContainerMetrics');
      
      if (response.statusCode == 200 && response.data != null) {
        print('成功获取容器指标');
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('获取容器指标失败: $e');
      return null;
    }
  }

  /// 获取应用监控数据
  /// API: application.readAppMonitoring
  /// 注意：需要传入 appName 而不是 applicationId
  Future<Map<String, dynamic>?> getAppMonitoring(String appName) async {
    try {
      final response = await _apiClient.get(
        '/application.readAppMonitoring',
        params: {'appName': appName},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        print('成功获取应用 $appName 的监控数据');
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('获取应用监控失败: $e');
      return null;
    }
  }

  /// 获取监控令牌
  /// API: user.getMetricsToken
  Future<String?> getMetricsToken() async {
    try {
      final response = await _apiClient.get('/user.getMetricsToken');
      
      if (response.statusCode == 200 && response.data != null) {
        // 返回的可能是 {"token": "xxx"} 或直接是 token 字符串
        if (response.data is Map) {
          return response.data['token'] as String?;
        }
        return response.data as String?;
      }
      return null;
    } catch (e) {
      print('获取监控令牌失败: $e');
      return null;
    }
  }

  /// 获取 Docker 容器列表
  /// API: docker.getContainers
  Future<List<DockerContainerModel>> getDockerContainers() async {
    try {
      final response = await _apiClient.get('/docker.getContainers');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data.map((json) => DockerContainerModel.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('获取容器列表失败: $e');
      return [];
    }
  }

  /// 获取所有证书
  /// API: certificates.all (注意是复数)
  Future<List<CertificateModel>> getAllCertificates() async {
    try {
      final response = await _apiClient.get('/certificates.all');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data as List<dynamic>;
        final certificates = data.map((json) => CertificateModel.fromJson(json)).toList();
        print('成功获取 ${certificates.length} 个证书');
        return certificates;
      }
      print('获取证书返回状态码: ${response.statusCode}');
      return [];
    } catch (e) {
      print('获取证书列表失败: $e');
      return [];
    }
  }
}

