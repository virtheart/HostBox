import 'package:flutter/foundation.dart';
import '../models/swarm_node_model.dart';
import 'api_client.dart';

/// Swarm 集群服务
class SwarmService {
  final ApiClient _apiClient = ApiClient();

  /// 获取 Swarm 节点列表
  Future<List<SwarmNodeModel>> getNodes() async {
    try {
      debugPrint('🚀 [Swarm API] 开始请求: GET /swarm.getNodes');
      final response = await _apiClient.get('/swarm.getNodes');
      
      debugPrint('📡 [Swarm API] HTTP Status: ${response.statusCode}');
      debugPrint('📊 [Swarm API] Response Type: ${response.data.runtimeType}');
      debugPrint('📦 [Swarm API] Response Data:');
      debugPrint('${response.data}');

      if (response.statusCode == 200) {
        final data = response.data;
        
        // 处理不同的响应格式
        List<dynamic> nodesList = [];
        if (data is List) {
          debugPrint('✅ [Swarm API] 响应格式: List (直接数组)');
          nodesList = data;
        } else if (data is Map && data['nodes'] != null) {
          debugPrint('✅ [Swarm API] 响应格式: Map with "nodes" key');
          nodesList = data['nodes'];
        } else if (data is Map && data['data'] != null) {
          debugPrint('✅ [Swarm API] 响应格式: Map with "data" key');
          nodesList = data['data'];
        } else {
          debugPrint('⚠️ [Swarm API] 未知的响应格式，尝试作为 Map 解析');
          debugPrint('Available keys: ${data is Map ? data.keys.toList() : 'Not a Map'}');
        }

        debugPrint('📝 [Swarm API] 解析到 ${nodesList.length} 个节点');
        
        if (nodesList.isNotEmpty) {
          debugPrint('📋 [Swarm API] 第一个节点示例:');
          debugPrint('${nodesList.first}');
        }
        
        return nodesList
            .map((json) => SwarmNodeModel.fromJson(json))
            .toList();
      } else {
        debugPrint('❌ [Swarm API] 请求失败: ${response.statusCode}');
        throw Exception('Failed to load Swarm nodes: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      debugPrint('💥 [Swarm API] 异常: $e');
      debugPrint('📍 [Swarm API] Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// 获取节点详细信息
  Future<SwarmNodeModel?> getNodeInfo(String nodeId) async {
    try {
      final response = await _apiClient.post('/swarm.getNodeInfo', data: {
        'nodeId': nodeId,
      });

      debugPrint('🔍 Node Info API Response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = response.data;
        return SwarmNodeModel.fromJson(data);
      } else {
        debugPrint('❌ Failed to fetch node info: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('💥 Error in getNodeInfo: $e');
      return null;
    }
  }

  /// 获取节点上的应用列表
  Future<List<NodeAppModel>> getNodeApps(String nodeId) async {
    try {
      final response = await _apiClient.post('/swarm.getNodeApps', data: {
        'nodeId': nodeId,
      });

      debugPrint('🔍 Node Apps API Response: ${response.statusCode}');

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
        debugPrint('❌ Failed to fetch node apps: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('💥 Error in getNodeApps: $e');
      return [];
    }
  }
}

