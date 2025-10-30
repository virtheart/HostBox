import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../monitor_controller.dart';
import 'swarm_node_card.dart';
import 'swarm_api_test_page.dart';
import '../../cluster/cluster_manage_page.dart';

/// Swarm 集群 Tab
class SwarmClusterTab extends GetView<MonitorController> {
  const SwarmClusterTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingNodes.value) {
        return _buildLoadingState();
      }

      if (controller.hasError.value) {
        return _buildErrorState();
      }

      if (controller.nodes.isEmpty) {
        return _buildEmptyState();
      }

      return RefreshIndicator(
        onRefresh: controller.refreshNodes,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 集群概览卡片
            _buildClusterOverview(),
            const SizedBox(height: 16),
            
            // 节点列表标题和添加按钮
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'swarm_nodes_list'.tr,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Row(
                  children: [
                    // API 测试按钮
                    IconButton(
                      onPressed: () {
                        Get.to(() => const SwarmApiTestPage());
                      },
                      icon: const Icon(Icons.bug_report_outlined),
                      tooltip: 'API 测试',
                      color: AppColors.orange,
                    ),
                    IconButton(
                      onPressed: controller.refreshNodes,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'swarm_refresh'.tr,
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Get.to(() => const ClusterManagePage());
                      },
                      icon: const Icon(Icons.settings, size: 18),
                      label: Text('swarm_manage_cluster'.tr),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // 节点列表
            ...controller.nodes.map((node) {
              return SwarmNodeCard(
                node: node,
                onTap: () => _handleNodeTap(node),
                onRemove: null, // 移除功能移到集群管理页面
              );
            }),
            
            const SizedBox(height: 100), // 底部导航栏空间
          ],
        ),
      );
    });
  }

  /// 集群概览卡片
  Widget _buildClusterOverview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.9),
            AppColors.geekblue.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.cloud_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'swarm_cluster_overview'.tr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      controller.clusterHealthStatus.tr,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // 统计数据
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  Icons.dns_outlined,
                  controller.totalNodes.toString(),
                  'swarm_total_nodes'.tr,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  Icons.admin_panel_settings_outlined,
                  controller.managerNodes.toString(),
                  'swarm_manager_nodes'.tr,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  Icons.dns,
                  controller.workerNodes.toString(),
                  'swarm_worker_nodes'.tr,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  Icons.check_circle_outline,
                  controller.onlineNodes.toString(),
                  'swarm_online_nodes'.tr,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.8),
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  /// 加载状态
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'swarm_loading_nodes'.tr,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// 错误状态
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: AppColors.red.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'swarm_msg_loading_failed'.tr,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: controller.refreshNodes,
            icon: const Icon(Icons.refresh),
            label: Text('swarm_refresh'.tr),
          ),
        ],
      ),
    );
  }

  /// 空状态
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 64,
            color: AppColors.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'swarm_no_nodes'.tr,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'swarm_no_nodes_desc'.tr,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Get.to(() => const ClusterManagePage());
            },
            icon: const Icon(Icons.settings),
            label: Text('swarm_manage_cluster'.tr),
          ),
        ],
      ),
    );
  }

  /// 处理节点点击
  void _handleNodeTap(node) {
    // TODO: 显示节点详情对话框
    Get.snackbar(
      'swarm_node_details'.tr,
      '${'swarm_node_hostname'.tr}: ${node.hostname}',
      snackPosition: SnackPosition.TOP,
    );
  }
}

