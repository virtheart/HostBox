import '../models/swarm_node_model.dart';
import 'api_client.dart';

/// Swarm 集群服务
class SwarmService {
  final ApiClient _apiClient = ApiClient();

  /// 获取 Swarm 节点列表
  Future<List<SwarmNodeModel>> getNodes() async {
    try {
      final response = await _apiClient.get('/swarm.getNodes');
      if (response.statusCode == 200) {
        final data = response.data;
        
        // 处理不同的响应格式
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
        throw Exception('Failed to load Swarm nodes: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// 获取节点详细信息
  Future<SwarmNodeModel?> getNodeInfo(String nodeId) async {
    try {
      final response = await _apiClient.post('/swarm.getNodeInfo', data: {
        'nodeId': nodeId,
      });
      if (response.statusCode == 200) {
        final data = response.data;
        return SwarmNodeModel.fromJson(data);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  /// 获取节点上的应用列表
  Future<List<NodeAppModel>> getNodeApps(String nodeId) async {
    try {
      final response = await _apiClient.post('/swarm.getNodeApps', data: {
        'nodeId': nodeId,
      });
      if (response.statusCode == 200) {
        final data = response.data;
        
        List<dynamic> appsList = [];
        if (data is List) {
          appsList = data;
        } else if (data is Map && data['apps'] != null) {
          appsList = data['apps'];
        } else if (data is Map && data['data'] != null) {
          appsList = data['data'];
        }

        return appsList
            .map((json) => NodeAppModel.fromJson(json))
            .toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
}

