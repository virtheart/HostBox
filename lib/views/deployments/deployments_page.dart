import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'deployments_controller.dart';
import '../../widgets/common/index.dart';
import 'widgets/deployment_card.dart';

/// 部署列表页面
class DeploymentsPage extends GetView<DeploymentsController> {
  final Color? gradientColor;
  
  const DeploymentsPage({
    super.key,
    this.gradientColor,
  });

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<DeploymentsController>()) {
      Get.put(DeploymentsController());
    }
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              (gradientColor ?? AppColors.primary).withValues(alpha: 0.1),
              Colors.white,
            ],
            stops: const [0.0, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 页面头部
              Obx(() => PageHeader(
                title: 'deployments_title'.tr,
                subtitle: 'deployments_count'.trParams({'count': '${controller.deployments.length}'}),
              )),
              const SizedBox(height: 20),
              // 部署列表
              Expanded(
                child: Obx(() => controller.isLoading.value
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: controller.loadDeployments,
                        child: controller.deployments.isEmpty
                            ? EmptyState(
                                icon: Icons.rocket_launch_outlined,
                                message: 'deployments_no_data'.tr,
                                description: 'deployments_no_data_desc'.tr,
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  bottom: 100, // 为底部导航栏留出空间
                                ),
                                itemCount: controller.deployments.length,
                                itemBuilder: (context, index) {
                                  return AnimatedListItem(
                                    index: index,
                                    animation: controller.animationController,
                                    child: DeploymentCard(
                                      deployment: controller.deployments[index],
                                    ),
                                  );
                                },
                              ),
                      )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
