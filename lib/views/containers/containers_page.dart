import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../config/app_colors.dart';
import 'containers_controller.dart';
import '../../widgets/common/index.dart';
import 'widgets/container_card.dart';

/// 容器列表页面
class ContainersPage extends GetView<ContainersController> {
  final Color? gradientColor;
  
  const ContainersPage({
    super.key,
    this.gradientColor,
  });

  @override
  Widget build(BuildContext context) {
    // 确保控制器只初始化一次
    if (!Get.isRegistered<ContainersController>()) {
      Get.put(ContainersController());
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
                title: 'containers_title'.tr,
                subtitle: 'containers_count'.trParams({'count': '${controller.containers.length}'}),
              )),
              const SizedBox(height: 20),
              // 容器列表
              Expanded(
                child: Obx(() => controller.isLoading.value
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: controller.loadContainers,
                        child: controller.containers.isEmpty
                            ? EmptyState(
                                icon: Icons.inventory_2_outlined,
                                message: 'containers_no_data'.tr,
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  bottom: 100, // 为底部导航栏留出空间
                                ),
                                itemCount: controller.containers.length,
                                itemBuilder: (context, index) {
                                  return AnimatedListItem(
                                    index: index,
                                    animation: controller.animationController,
                                    child: ContainerCard(
                                      container: controller.containers[index],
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
