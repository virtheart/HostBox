import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../models/deployment_model.dart';
import '../../../widgets/common/breathing_dot.dart';

/// 部署项组件
class DeploymentItem extends StatelessWidget {
  final DeploymentModel deployment;

  const DeploymentItem({
    super.key,
    required this.deployment,
  });

  /// 根据状态获取颜色
  Color get statusColor {
    switch (deployment.status?.toLowerCase()) {
      case 'success':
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

  /// 根据状态获取图标
  IconData get statusIcon {
    switch (deployment.status?.toLowerCase()) {
      case 'success':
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

  /// 是否显示呼吸灯
  bool get showBreathingDot {
    final status = deployment.status?.toLowerCase();
    return status == 'running' || status == 'done';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          // 跳转到部署详情页
          Get.toNamed('/deployment-detail', arguments: deployment);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(statusIcon, color: statusColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deployment.title ?? 'Unknown',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextPrimary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        // 状态呼吸灯 - 只在running或done状态显示
                        if (showBreathingDot)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: BreathingDot(
                              color: statusColor,
                              size: 6,
                            ),
                          ),
                        Text(
                          deployment.statusTextKey.tr,
                          style: TextStyle(
                            fontSize: 12,
                            color: statusColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                deployment.getRelativeTimeCount() > 0
                    ? deployment.getRelativeTimeKey().trParams({'count': '${deployment.getRelativeTimeCount()}'})
                    : deployment.getRelativeTimeKey().tr,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.getTextSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

