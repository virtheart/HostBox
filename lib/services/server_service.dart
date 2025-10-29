import '../models/server_model.dart';
import '../models/certificate_model.dart';
import 'api_client.dart';

/// 服务器服务
/// API 文档: https://docs.dokploy.com/docs/api
class ServerService {
  final ApiClient _apiClient = ApiClient();

  /// 获取服务器统计信息
  /// API: server.stats 或类似接口
  Future<ServerStatsModel?> getServerStats() async {
    try {
      // 注意：可能需要根据实际 API 调整路径
      final response = await _apiClient.get('/server.stats');
      
      if (response.statusCode == 200 && response.data != null) {
        return ServerStatsModel.fromJson(response.data);
      }
      return null;
    } catch (e) {
      print('获取服务器统计失败: $e');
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
  /// API: certificate.all
  Future<List<CertificateModel>> getAllCertificates() async {
    try {
      final response = await _apiClient.get('/certificate.all');
      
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

