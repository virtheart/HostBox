import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../services/swarm_service.dart';
import '../../../services/cluster_service.dart';
import 'dart:convert';

/// Swarm API 测试页面
/// 用于测试和查看 Swarm 相关接口的实际响应
class SwarmApiTestPage extends StatefulWidget {
  const SwarmApiTestPage({super.key});

  @override
  State<SwarmApiTestPage> createState() => _SwarmApiTestPageState();
}

class _SwarmApiTestPageState extends State<SwarmApiTestPage> {
  final SwarmService _swarmService = SwarmService();
  final ClusterService _clusterService = ClusterService();
  
  String _selectedApi = 'swarm.getNodes';
  bool _isLoading = false;
  String _response = '';
  int? _statusCode;

  final List<Map<String, dynamic>> _apis = [
    {
      'name': 'swarm.getNodes',
      'descriptionKey': 'swarm_api_get_nodes',
      'method': 'GET',
    },
    {
      'name': 'cluster.getNodes',
      'descriptionKey': 'cluster_api_get_nodes',
      'method': 'GET',
    },
  ];
  
  @override
  void initState() {
    super.initState();
    _response = 'swarm_api_test_no_response'.tr;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('swarm_api_test_title'.tr),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // API 选择器
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'swarm_api_test_select_api'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedApi,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  items: _apis.map((api) {
                    return DropdownMenuItem<String>(
                      value: api['name'] as String,
                      child: Text(
                        '${api['name']} - ${(api['descriptionKey'] as String).tr}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedApi = value!;
                      _response = 'swarm_api_test_no_response'.tr;
                      _statusCode = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                
                // 测试按钮
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _testApi,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.play_arrow),
                    label: Text(_isLoading ? 'swarm_api_test_running'.tr : 'swarm_api_test_run'.tr),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // 响应结果
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'swarm_api_test_response'.tr,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (_statusCode != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _statusCode == 200
                                ? AppColors.green.withValues(alpha: 0.1)
                                : AppColors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'HTTP $_statusCode',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _statusCode == 200
                                  ? AppColors.green
                                  : AppColors.red,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (_response.isNotEmpty && 
                          _response != 'swarm_api_test_no_response'.tr)
                        IconButton(
                          onPressed: _copyResponse,
                          icon: const Icon(Icons.copy, size: 20),
                          tooltip: 'swarm_api_test_copy_response'.tr,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade900,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          _response,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Colors.white,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _testApi() async {
    setState(() {
      _isLoading = true;
      _response = '正在请求接口...';
      _statusCode = null;
    });

    try {
      if (_selectedApi == 'swarm.getNodes') {
        await _testSwarmGetNodes();
      } else if (_selectedApi == 'cluster.getNodes') {
        await _testClusterGetNodes();
      }
    } catch (e) {
      setState(() {
        _response = '❌ 请求失败:\n\n$e';
        _statusCode = null;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testSwarmGetNodes() async {
    try {
      final nodes = await _swarmService.getNodes();
      
      setState(() {
        _statusCode = 200;
        _response = '''
✅ 成功获取 Swarm 节点

📊 统计信息:
- 总节点数: ${nodes.length}
- Manager 节点: ${nodes.where((n) => n.isManager).length}
- Worker 节点: ${nodes.where((n) => n.isWorker).length}
- 在线节点: ${nodes.where((n) => n.isOnline).length}

📦 原始数据 (JSON):

${const JsonEncoder.withIndent('  ').convert(
  nodes.map((n) => n.toJson()).toList()
)}
''';
      });
    } catch (e) {
      setState(() {
        _response = '❌ 请求失败:\n\n$e';
      });
    }
  }

  Future<void> _testClusterGetNodes() async {
    try {
      final nodes = await _clusterService.getNodes();
      
      setState(() {
        _statusCode = 200;
        _response = '''
✅ 成功获取 Cluster 节点

📊 统计信息:
- 总节点数: ${nodes.length}
- Manager 节点: ${nodes.where((n) => n.isManager).length}
- Worker 节点: ${nodes.where((n) => n.isWorker).length}
- 在线节点: ${nodes.where((n) => n.isOnline).length}

📦 原始数据 (JSON):

${const JsonEncoder.withIndent('  ').convert(
  nodes.map((n) => n.toJson()).toList()
)}
''';
      });
    } catch (e) {
      setState(() {
        _response = '❌ 请求失败:\n\n$e';
      });
    }
  }

  void _copyResponse() {
    Clipboard.setData(ClipboardData(text: _response));
    Get.snackbar(
      'swarm_api_test_copied'.tr,
      'swarm_api_test_copied_msg'.tr,
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
    );
  }
}

