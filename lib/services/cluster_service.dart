import 'package:flutter/foundation.dart';
import '../models/swarm_node_model.dart';
import 'api_client.dart';

/// 集群管理服务
class ClusterService {
  final ApiClient _apiClient = ApiClient();

  /// 获取集群节点列表
  Future<List<SwarmNodeModel>> getNodes() async {
    try {
      debugPrint('🚀 [Cluster API] 开始请求: GET /cluster.getNodes');
      final response = await _apiClient.get('/cluster.getNodes');
      
      debugPrint('📡 [Cluster API] HTTP Status: ${response.statusCode}');
      debugPrint('📊 [Cluster API] Response Type: ${response.data.runtimeType}');
      debugPrint('📦 [Cluster API] Response Data:');
      debugPrint('${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        
        List<dynamic> nodesList = [];
        if (data is List) {
          debugPrint('✅ [Cluster API] 响应格式: List (直接数组)');
          nodesList = data;
        } else if (data is Map && data['nodes'] != null) {
          debugPrint('✅ [Cluster API] 响应格式: Map with "nodes" key');
          nodesList = data['nodes'];
        } else if (data is Map && data['data'] != null) {
          debugPrint('✅ [Cluster API] 响应格式: Map with "data" key');
          nodesList = data['data'];
        } else {
          debugPrint('⚠️ [Cluster API] 未知的响应格式，尝试作为 Map 解析');
          debugPrint('Available keys: ${data is Map ? data.keys.toList() : 'Not a Map'}');
        }

        debugPrint('📝 [Cluster API] 解析到 ${nodesList.length} 个节点');
        
        if (nodesList.isNotEmpty) {
          debugPrint('📋 [Cluster API] 第一个节点示例:');
          debugPrint('${nodesList.first}');
        }
        
        return nodesList
            .map((json) => SwarmNodeModel.fromJson(json))
            .toList();
      } else {
        debugPrint('❌ [Cluster API] 请求失败: ${response.statusCode}');
        throw Exception('Failed to load cluster nodes: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      debugPrint('💥 [Cluster API] 异常: $e');
      debugPrint('📍 [Cluster API] Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// 获取 Worker 节点加入命令
  /// 
  /// 返回格式：
  /// {
  ///   "command": "docker swarm join --token SWMTKN-xxx 10.0.1.8:2377",
  ///   "version": "28.5.1"
  /// }
  Future<Map<String, dynamic>?> addWorker({
    String nodeIp = '',
    String joinToken = '',
  }) async {
    try {
      debugPrint('🚀 [Cluster API] 开始请求: GET /cluster.addWorker');
      
      final response = await _apiClient.get('/cluster.addWorker');

      debugPrint('📡 [Cluster API] HTTP Status: ${response.statusCode}');
      debugPrint('📊 [Cluster API] Response Type: ${response.data.runtimeType}');
      debugPrint('📦 [Cluster API] Response Data: ${response.data}');

      if (response.statusCode == 200) {
        debugPrint('✅ Worker join command generated successfully');
        return response.data as Map<String, dynamic>;
      } else {
        debugPrint('❌ Failed to get worker command: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('💥 Error in addWorker: $e');
      return null;
    }
  }

  /// 获取 Manager 节点加入命令
  /// 
  /// 返回格式：
  /// {
  ///   "command": "docker swarm join --token SWMTKN-xxx 10.0.1.8:2377",
  ///   "version": "28.5.1"
  /// }
  Future<Map<String, dynamic>?> addManager({
    String nodeIp = '',
    String joinToken = '',
  }) async {
    try {
      debugPrint('🚀 [Cluster API] 开始请求: GET /cluster.addManager');
      
      final response = await _apiClient.get('/cluster.addManager');

      debugPrint('📡 [Cluster API] HTTP Status: ${response.statusCode}');
      debugPrint('📊 [Cluster API] Response Type: ${response.data.runtimeType}');
      debugPrint('📦 [Cluster API] Response Data: ${response.data}');

      if (response.statusCode == 200) {
        debugPrint('✅ Manager join command generated successfully');
        return response.data as Map<String, dynamic>;
      } else {
        debugPrint('❌ Failed to get manager command: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('💥 Error in addManager: $e');
      return null;
    }
  }

  /// 移除 Worker 节点
  Future<bool> removeWorker({
    required String nodeId,
    bool force = false,
  }) async {
    try {
      final response = await _apiClient.post('/cluster.removeWorker', data: {
        'nodeId': nodeId,
        'force': force,
      });

      debugPrint('🔍 Remove Worker API Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        debugPrint('✅ Worker node removed successfully');
        return true;
      } else {
        debugPrint('❌ Failed to remove worker: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('💥 Error in removeWorker: $e');
      return false;
    }
  }
}

