import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../config/app_colors.dart';
import '../../../widgets/common/breathing_dot.dart';
import '../service_detail_controller.dart';

/// 服务详情页头部组件
class ServiceHeaderWidget extends GetView<ServiceDetailController> {
  const ServiceHeaderWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final serviceName = controller.serviceName;
      final appName = controller.appName;

      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.getSurface(context),
              AppColors.getBackground(context),
            ],
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // 返回按钮
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Get.back();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.getTextSecondary(context).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new,
                    size: 18,
                    color: AppColors.getTextSecondary(context),
                  ),
                  ),
                ),
                const SizedBox(width: 12),

                // 服务图标
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: controller.serviceGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: controller.serviceColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    controller.serviceIcon,
                    color: Colors.white, // 在渐变背景上保持白色图标
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),

                // 标题和状态
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        serviceName,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.getTextPrimary(context),
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            controller.serviceTypeDisplay,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.getTextSecondary(context),
                            ),
                          ),
                          if (controller.status.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            BreathingDot(
                              color: controller.statusColor,
                              size: 6,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              controller.status,
                              style: TextStyle(
                                fontSize: 11,
                                color: controller.statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // 操作菜单
                PopupMenuButton<String>(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.purple.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.more_vert,
                      color: Colors.white, // 在渐变背景上保持白色图标
                      size: 18,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  offset: const Offset(0, 10),
                  itemBuilder: (context) => controller.getMenuActions(),
                  onSelected: controller.handleMenuAction,
                ),
              ],
            ),
            // 服务标识符（支持长按复制）
            if (appName.isNotEmpty) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onLongPress: () {
                  // 轻微震动反馈
                  HapticFeedback.lightImpact();
                  // 复制到剪贴板
                  Clipboard.setData(ClipboardData(text: appName));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.getSurface(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.getBorder(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.fingerprint,
                        size: 14,
                        color: AppColors.getTextSecondary(context),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appName,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.getTextSecondary(context),
                            fontFamily: 'monospace',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      );
    });
  }
}

