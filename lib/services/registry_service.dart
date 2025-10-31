import 'package:get/get.dart';
import 'api_client.dart';

/// 镜像仓库服务
class RegistryService extends GetxService {
  final ApiClient _apiClient = Get.find();

  /// 获取所有镜像仓库
  Future<List<Map<String, dynamic>>> getAllRegistries() async {
    try {
      final response = await _apiClient.get('/registry.all');
      
      if (response.statusCode == 200 && response.data != null) {
        final List<dynamic> data = response.data is List 
            ? response.data as List
            : [];
        
        return data.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  /// 获取单个镜像仓库
  Future<Map<String, dynamic>?> getOneRegistry(String registryId) async {
    try {
      final response = await _apiClient.get(
        '/registry.one',
        params: {'registryId': registryId},
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// 创建镜像仓库
  Future<Map<String, dynamic>?> createRegistry({
    required String registryName,
    required String username,
    required String password,
    required String registryUrl,
    required String registryType,
    String? imagePrefix,
    String? serverId,
  }) async {
    try {
      final response = await _apiClient.post(
        '/registry.create',
        data: {
          'registryName': registryName,
          'username': username,
          'password': password,
          'registryUrl': registryUrl,
          'registryType': registryType,
          'imagePrefix': imagePrefix,
          'serverId': serverId,
        },
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  /// 测试镜像仓库连接
  Future<bool> testRegistry({
    required String username,
    required String password,
    required String registryUrl,
    required String registryType,
    String? imagePrefix,
    String? serverId,
  }) async {
    try {
      final response = await _apiClient.post(
        '/registry.testRegistry',
        data: {
          'username': username,
          'password': password,
          'registryUrl': registryUrl,
          'registryType': registryType,
          'imagePrefix': imagePrefix,
          'serverId': serverId,
        },
      );
      
      return response.statusCode == 200;
    } catch (e) {
      rethrow;
    }
  }

  /// 删除镜像仓库
  Future<bool> removeRegistry(String registryId) async {
    try {
      final response = await _apiClient.post(
        '/registry.remove',
        data: {'registryId': registryId},
      );
      
      return response.statusCode == 200;
    } catch (e) {
      rethrow;
    }
  }

  /// 更新镜像仓库
  Future<Map<String, dynamic>?> updateRegistry({
    required String registryId,
    required String registryName,
    required String username,
    required String password,
    required String registryUrl,
    required String registryType,
    String? imagePrefix,
    String? serverId,
  }) async {
    try {
      final response = await _apiClient.post(
        '/registry.update',
        data: {
          'registryId': registryId,
          'registryName': registryName,
          'username': username,
          'password': password,
          'registryUrl': registryUrl,
          'registryType': registryType,
          'imagePrefix': imagePrefix,
          'serverId': serverId,
        },
      );
      
      if (response.statusCode == 200 && response.data != null) {
        return response.data as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}

