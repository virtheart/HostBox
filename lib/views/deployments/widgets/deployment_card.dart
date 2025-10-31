import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/deployment_model.dart';
import '../../../widgets/common/index.dart';

/// 部署卡片组件
class DeploymentCard extends StatelessWidget {
  final DeploymentModel deployment;
  
  const DeploymentCard({
    super.key,
    required this.deployment,
  });

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor(deployment.status);
    final icon = _getStatusIcon(deployment.status);
    final isRunning = deployment.status?.toLowerCase() == 'running' ||
                      deployment.status?.toLowerCase() == 'done';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: color.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${'msg_view_deployment'.tr}: ${deployment.title ?? 'status_unknown'.tr}'),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // 状态图标
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                // 部署信息
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deployment.title ?? 'status_unknown'.tr,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.getTextPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          StatusBadge(
                            text: deployment.statusTextKey.tr,
                            color: color,
                            useBreathing: isRunning,
                            dotSize: 6,
                            fontSize: 12,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        deployment.getRelativeTimeCount() > 0
                            ? deployment.getRelativeTimeKey().trParams({'count': '${deployment.getRelativeTimeCount()}'})
                            : deployment.getRelativeTimeKey().tr,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 获取状态颜色
  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'done':
        return AppColors.green;
      case 'running':
        return AppColors.orange;
      case 'error':
        return AppColors.red;
      case 'cancelled':
        return AppColors.textSecondary;
      default:
        return AppColors.textSecondary;
    }
  }

  /// 获取状态图标
  IconData _getStatusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'success':
      case 'done':
        return Icons.check_circle;
      case 'running':
        return Icons.sync;
      case 'error':
        return Icons.error;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }
}

