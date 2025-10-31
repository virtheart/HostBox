import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import '../../controllers/main_controller.dart';
import 'home_controller.dart';
import '../deployments/deployments_page.dart';
import '../containers/containers_page.dart';
import 'widgets/home_header.dart';
import 'widgets/quick_entry_card.dart';
import 'widgets/deployment_list.dart';
import 'widgets/project_grid.dart';

/// 首页 - 仪表盘
/// 
/// API 接口映射：
/// - 项目列表：project.all
/// - 容器信息：docker.getContainers
/// - 证书列表：certificates.all
/// - 部署历史：deployment.all
class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<HomeController>()) {
      Get.put(HomeController());
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: controller.refreshData,
            child: ListView(
              padding: const EdgeInsets.only(
                left: 12,
                right: 12,
                top: 12,
                bottom: 100, // 为底部导航栏留出空间
              ),
              children: [
                // 页面标题和用户信息
                _buildAnimatedWidget(const HomeHeader(), 0),
                const SizedBox(height: 20),
                
                // 快速入口卡片 - API: project.all, docker.getContainers, certificates.all
                Obx(() => _buildAnimatedWidget(
                  QuickEntryCard(
                    projects: controller.projects,
                    containerCount: controller.containerCount.value,
                    certificateCount: controller.certificateCount.value,
                    onNewApp: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('feature_in_development'.tr)),
                      );
                    },
                    onNewProject: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('feature_in_development'.tr)),
                      );
                    },
                    onViewContainers: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ContainersPage(
                            gradientColor: AppColors.primary,
                          ),
                        ),
                      );
                    },
                  ),
                  0.15,
                )),
                const SizedBox(height: 16),
                
                // 最近部署 - API: deployment.all
                Obx(() => _buildAnimatedWidget(
                  DeploymentList(
                    deployments: controller.recentDeployments,
                    isLoading: controller.isLoading.value,
                    onViewAll: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DeploymentsPage(
                            gradientColor: AppColors.primary,
                          ),
                        ),
                      );
                    },
                  ),
                  0.3,
                )),
                const SizedBox(height: 16),
                
                // 活跃项目 - API: project.all
                Obx(() => _buildAnimatedWidget(
                  ProjectGrid(
                    projects: controller.projects,
                    isLoading: controller.isLoading.value,
                    onViewAll: () {
                      // 切换到项目页面（底部导航索引1）
                      Get.find<MainController>().changePage(1);
                    },
                  ),
                  0.45,
                )),
                const SizedBox(height: 100), // 底部导航栏空间
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 动画包装器
  Widget _buildAnimatedWidget(Widget child, double delay) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: controller.pageAnimationController,
        curve: Interval(delay, delay + 0.4, curve: Curves.easeOut),
      ),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: controller.pageAnimationController,
          curve: Interval(delay, delay + 0.4, curve: Curves.easeOut),
        )),
        child: child,
      ),
    );
  }
}
