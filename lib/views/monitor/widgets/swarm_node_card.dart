import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/swarm_node_model.dart';
import '../../../widgets/common/status_badge.dart';

/// Swarm 节点卡片
class SwarmNodeCard extends StatelessWidget {
  final SwarmNodeModel node;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const SwarmNodeCard({
    super.key,
    required this.node,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 节点标题行
                Row(
                  children: [
                    // 角色图标
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _getRoleColor().withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        node.isManager ? Icons.admin_panel_settings : Icons.dns,
                        color: _getRoleColor(),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    // 主机名和 Leader 标识
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  node.hostname,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.getTextPrimary(context),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (node.isLeader) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: AppColors.gold.withValues(alpha: 0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    'swarm_role_leader'.tr,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            node.roleTextKey.tr,
                            style: TextStyle(
                              fontSize: 12,
                              color: _getRoleColor(),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // 状态徽章
                    StatusBadge(
                      text: node.statusTextKey.tr,
                      color: node.isOnline ? AppColors.green : AppColors.red,
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // 节点信息网格
                _buildInfoGrid(),
                
                // 移除按钮（仅 Worker 节点显示）
                if (!node.isManager && onRemove != null) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: Text('swarm_remove_node'.tr),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.red,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoGrid() {
    return Row(
      children: [
        Expanded(
          child: _buildInfoItem(
            Icons.dns_outlined,
            'swarm_node_id'.tr,
            node.id.substring(0, 12),
          ),
        ),
        Expanded(
          child: _buildInfoItem(
            Icons.verified_outlined,
            'swarm_node_availability'.tr,
            node.availabilityTextKey.tr,
          ),
        ),
        Expanded(
          child: _buildInfoItem(
            Icons.settings_outlined,
            'Engine',
            node.formattedEngineVersion,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Color _getRoleColor() {
    return node.isManager ? AppColors.purple : AppColors.cyan;
  }
}

