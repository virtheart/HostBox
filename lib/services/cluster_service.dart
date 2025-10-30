import '../models/swarm_node_model.dart';
import 'api_client.dart';

/// 集群管理服务
class ClusterService {
  final ApiClient _apiClient = ApiClient();

  /// 获取集群节点列表
  Future<List<SwarmNodeModel>> getNodes() async {
    try {
      final response = await _apiClient.get('/cluster.getNodes');
      if (response.statusCode == 200) {
        final data = response.data;
        
        List<dynamic> nodesList = [];
        if (data is List) {
          nodesList = data;
        } else if (data is Map && data['nodes'] != null) {
          nodesList = data['nodes'];
        } else if (data is Map && data['data'] != null) {
          nodesList = data['data'];
        }
        
        return nodesList
            .map((json) => SwarmNodeModel.fromJson(json))
            .toList();
      } else {
        throw Exception('Failed to load cluster nodes: ${response.statusCode}');
      }
    } catch (e) {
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
      final response = await _apiClient.get('/cluster.addWorker');
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        return null;
      }
    } catch (e) {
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
      final response = await _apiClient.get('/cluster.addManager');
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        return null;
      }
    } catch (e) {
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
      if (response.statusCode == 200) {
        return true;
      } else {
        return false;
      }
    } catch (e) {
      return false;
    }
  }
}

