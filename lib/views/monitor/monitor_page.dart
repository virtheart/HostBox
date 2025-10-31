import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'monitor_controller.dart';
import 'widgets/server_monitor_tab.dart';
import 'widgets/swarm_cluster_tab.dart';

/// 监控与集群管理页面
class MonitorPage extends GetView<MonitorController> {
  const MonitorPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<MonitorController>()) {
      Get.put(MonitorController());
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: AppColors.getBackgroundGradient(context),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 页面标题
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'monitor_title'.tr,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Tab 栏 - 现代化设计
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: _buildModernTabBar(),
              ),
              
              // Tab 内容 - 带动画
              Expanded(
                child: Obx(() {
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeInOut,
                    switchOutCurve: Curves.easeInOut,
                    transitionBuilder: (Widget child, Animation<double> animation) {
                      // 组合淡入淡出和轻微滑动
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.03, 0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          )),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey<int>(controller.currentTabIndex.value),
                      child: controller.currentTabIndex.value == 0
                          ? const ServerMonitorTab()
                          : const SwarmClusterTab(),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建现代化的 Tab 栏
  Widget _buildModernTabBar() {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.getTextSecondary(context).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildTabItem(
                context: context,
                index: 0,
                icon: Icons.monitor_outlined,
                activeIcon: Icons.monitor,
                label: 'swarm_tab_server'.tr,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _buildTabItem(
                context: context,
                index: 1,
                icon: Icons.cloud_outlined,
                activeIcon: Icons.cloud,
                label: 'swarm_tab_cluster'.tr,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建单个 Tab 项
  Widget _buildTabItem({
    required BuildContext context,
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    return Obx(() {
      final isActive = controller.currentTabIndex.value == index;
      
      return GestureDetector(
        onTap: () => controller.changePage(index),
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          tween: Tween(begin: 1.0, end: isActive ? 1.0 : 0.95),
          builder: (builderContext, scale, child) {
            return Transform.scale(
              scale: scale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.getSurface(context) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(
                          scale: animation,
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: Icon(
                        isActive ? activeIcon : icon,
                        key: ValueKey(isActive),
                        size: 20,
                        color: isActive ? AppColors.primary : AppColors.getTextSecondary(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                          color: isActive ? AppColors.primary : AppColors.getTextSecondary(context),
                        ),
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }
}
